#!/bin/bash
# Packs a built app as an IPA and checks that it holds everything it needs
# after a sideloading tool has signed it again.
#
#   create-ipa.sh <LibreWolf.app> <output .ipa>

set -euo pipefail

APP="$1"
mkdir -p "$(dirname "$2")"
IPA="$(cd "$(dirname "$2")" && pwd)/$(basename "$2")"

fail() { echo "FAIL: $1"; exit 1; }

FRAMEWORKS="$APP/Frameworks"
ENGINE="$FRAMEWORKS/GeckoView.framework/Frameworks"

for binary in "$APP/LibreWolf" "$APP/PlugIns/Reynard Helper.appex/Reynard Helper" \
	"$FRAMEWORKS/XUL" "$FRAMEWORKS"/*.dylib "$FRAMEWORKS/GeckoView.framework/GeckoView"; do
	[ -f "$binary" ] || fail "missing $binary"
	# Platform 2 is iOS; the simulator is 7.
	vtool -show-build "$binary" | grep -qE "platform (IOS|2)$" || fail "$binary is not built for iPad"
	if otool -L "$binary" | grep -q "WebKit.framework"; then fail "$binary uses WebKit"; fi
done
echo "ok: every binary is for iPad and none uses WebKit"

[ -f "$APP/Assets.car" ] || fail "the app icon is missing"
plutil -extract CFBundleIcons~ipad raw "$APP/Info.plist" > /dev/null || fail "the app icon is not registered"
echo "ok: icon"

find "$ENGINE" -name librewolf.cfg | grep -q . || fail "LibreWolf's settings are missing"
grep -rq "uBlock0@raymondhill.net" --include=policies.json "$ENGINE" || fail "uBlock Origin is not set up"
echo "ok: LibreWolf settings and uBlock Origin"

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT
mkdir "$WORK/Payload"
cp -R "$APP" "$WORK/Payload/"
rm -f "$IPA"
(cd "$WORK" && zip -qry "$IPA" Payload -x "*.DS_Store")
ls -lh "$IPA"
