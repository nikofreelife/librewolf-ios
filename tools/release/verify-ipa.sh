#!/bin/bash

# Checks that an IPA contains everything LibreWolf needs to run after it is
# re-signed by a sideloading tool.

set -euo pipefail

IPA="$1"
WORK_DIR="$(mktemp -d)"
trap 'rm -rf "$WORK_DIR"' EXIT
unzip -q "$IPA" -d "$WORK_DIR"
APP="$WORK_DIR/Payload/Reynard.app"

fail() { echo "FAIL: $1"; exit 1; }
expect() { [ "$2" = "$3" ] || fail "$1: expected '$3', got '$2'"; echo "ok: $1 = $2"; }
plist() { plutil -extract "$2" raw "$1"; }

expect "bundle id" "$(plist "$APP/Info.plist" CFBundleIdentifier)" "io.github.nikofreelife.librewolf"
expect "display name" "$(plist "$APP/Info.plist" CFBundleDisplayName)" "LibreWolf"
expect "helper id" "$(plist "$APP/PlugIns/Reynard Helper.appex/Info.plist" CFBundleIdentifier)" "io.github.nikofreelife.librewolf.Helper"
expect "share extension id" "$(plist "$APP/PlugIns/OpenIn.appex/Info.plist" CFBundleIdentifier)" "io.github.nikofreelife.librewolf.OpenIn"
plutil -extract UIDeviceFamily json -o - "$APP/Info.plist" | grep -q 2 || fail "iPad is not a supported device family"
echo "ok: iPad supported"

for binary in "$APP/Reynard" "$APP/PlugIns/Reynard Helper.appex/Reynard Helper" "$APP/PlugIns/OpenIn.appex/OpenIn"; do
	[ -f "$binary" ] || fail "missing $binary"
	lipo -archs "$binary" | grep -q arm64 || fail "$binary is not arm64"
	echo "ok: $(basename "$binary") is $(lipo -archs "$binary")"
	otool -L "$binary" | grep -i "WebKit.framework" && fail "$binary links WebKit" || true
done
echo "ok: no WebKit linkage"

XUL="$(find "$APP" -name XUL -type f | head -n 1)"
[ -n "$XUL" ] || fail "Gecko (XUL) is missing"
otool -l "$XUL" | grep -A4 LC_BUILD_VERSION | grep -q "platform 2" || fail "XUL is not an iOS binary"
echo "ok: Gecko present ($(du -h "$XUL" | cut -f1))"

echo "8e2ab7a53250b3543318fe5bf98c5017333296b5d24d6070add67142818d10fe  $APP/uBlock0@raymondhill.net.xpi" | shasum -a 256 -c - || fail "uBlock Origin is missing or modified"

OMNI="$(find "$APP" -name omni.ja | head -n 1)"
PREFS_DIR="$WORK_DIR/prefs"
mkdir -p "$PREFS_DIR"
if [ -n "$OMNI" ]; then
	unzip -qo "$OMNI" 'defaults/*' -d "$PREFS_DIR" || true
fi
PREFS="$(grep -rlF 'librewolf.cfg.version' "$PREFS_DIR" "$APP" --include='*.js' | head -n 1)"
[ -n "$PREFS" ] || fail "LibreWolf preferences are not in the engine"
grep -qF 'pref("privacy.resistFingerprinting", true)' "$PREFS" || fail "resistFingerprinting is not on by default"
grep -qF 'pref("toolkit.telemetry.enabled", false, locked)' "$PREFS" || fail "telemetry is not locked off"
echo "ok: LibreWolf preferences compiled in"
echo "All checks passed."
