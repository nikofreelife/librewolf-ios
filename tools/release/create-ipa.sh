#!/bin/sh

set -eu

SCRIPT_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
ROOT_DIR="$(CDPATH= cd -- "$SCRIPT_DIR/../.." && pwd)"
APP_PATH="$ROOT_DIR/dist/Reynard.xcarchive/Products/Applications/Reynard.app"
WORK_DIR="$ROOT_DIR/dist/ipa"
OUTPUT="$ROOT_DIR/dist/LibreWolf.ipa"
BUNDLE_ID="io.github.nikofreelife.librewolf"

if [ ! -d "$APP_PATH" ]; then
	echo "Missing archive output at $APP_PATH"
	echo "Run tools/release/build-app.sh first."
	exit 1
fi

plutil -replace CFBundleIdentifier -string "$BUNDLE_ID" "$APP_PATH/Info.plist"
plutil -replace NSUserActivityTypes -json "[\"$BUNDLE_ID.UserActivity.create-window\"]" "$APP_PATH/Info.plist"
plutil -replace CFBundleIdentifier -string "$BUNDLE_ID.Helper" "$APP_PATH/PlugIns/Reynard Helper.appex/Info.plist"
plutil -replace CFBundleIdentifier -string "$BUNDLE_ID.OpenIn" "$APP_PATH/PlugIns/OpenIn.appex/Info.plist"

rm -rf "$WORK_DIR" "$OUTPUT"
mkdir -p "$WORK_DIR/Payload"
cp -R "$APP_PATH" "$WORK_DIR/Payload/"

cd "$WORK_DIR"
zip -qr "$OUTPUT" Payload -x "._*" -x ".DS_Store" -x "__MACOSX"
ls -l "$OUTPUT"
