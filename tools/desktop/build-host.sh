#!/bin/bash
# Wraps a built desktop engine in an iOS app.
#
#   build-host.sh <dist folder with bin/ and include/> <iphonesimulator|iphoneos> <output folder>

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/../.." && pwd)"
SRC="$ROOT_DIR/browser/Desktop"
DIST="$(cd "$1" && pwd)"
SDK="$2"
OUT="$3"
MIN_IOS=17.4

case "$SDK" in
	iphonesimulator) TRIPLE="arm64-apple-ios$MIN_IOS-simulator"; PLATFORM=iPhoneSimulator ;;
	iphoneos) TRIPLE="arm64-apple-ios$MIN_IOS"; PLATFORM=iPhoneOS ;;
	*) echo "Unknown SDK $SDK"; exit 1 ;;
esac

APP="$OUT/LibreWolf.app"
APPEX="$APP/PlugIns/Reynard Helper.appex"
FRAMEWORKS="$APP/Frameworks"
# The engine looks for its files at this fixed place inside the app.
ENGINE="$FRAMEWORKS/GeckoView.framework/Frameworks"

rm -rf "$APP"
mkdir -p "$APPEX" "$ENGINE"

cp "$DIST"/bin/*.dylib "$DIST/bin/XUL" "$FRAMEWORKS/"
rsync -a --exclude XUL --exclude '*.dylib' --exclude 'Test*' --exclude '*_unittest' "$DIST/bin/" "$ENGINE/"

mkdir -p "$ENGINE/browser/defaults/preferences"
cp "$SRC/ios.js" "$ENGINE/browser/defaults/preferences/ios.js"
if [ "$SDK" = iphonesimulator ]; then
	# The simulator lacks the graphics interfaces the engine uses.
	echo 'pref("gfx.webrender.software", true);' >> "$ENGINE/browser/defaults/preferences/ios.js"
fi

if [ "$SDK" = iphoneos ]; then
	# Symbols only used for debugging would double the size of the app.
	xcrun strip -S -x "$FRAMEWORKS/XUL"
fi

CLANG=(xcrun --sdk "$SDK" clang -target "$TRIPLE" -isysroot "$(xcrun --sdk "$SDK" --show-sdk-path)"
	-fobjc-arc -O2 -Wall -I "$DIST/include" -framework UIKit -framework Foundation)

"${CLANG[@]}" "$SRC/main.m" "$SRC/GeckoHost.m" "$FRAMEWORKS/XUL" \
	-Wl,-rpath,@executable_path/Frameworks -o "$APP/LibreWolf"
"${CLANG[@]}" -fapplication-extension -Wno-error "$SRC/helper.m" "$SRC/GeckoHost.m" "$FRAMEWORKS/XUL" \
	-Wl,-e,_NSExtensionMain -Wl,-rpath,@executable_path/../../Frameworks -o "$APPEX/Reynard Helper"

add_platform() {
	plutil -replace MinimumOSVersion -string "$MIN_IOS" "$1"
	plutil -replace CFBundleSupportedPlatforms -json "[\"$PLATFORM\"]" "$1"
	plutil -replace DTPlatformName -string "$SDK" "$1"
}

cp "$SRC/Info.plist" "$APP/Info.plist"
add_platform "$APP/Info.plist"
ICON="$(mktemp -d)/icon.plist"
xcrun actool "$ROOT_DIR/browser/Reynard/Resources/Assets.xcassets" --compile "$APP" \
	--platform "$SDK" --minimum-deployment-target "$MIN_IOS" \
	--target-device ipad --target-device iphone \
	--app-icon AppIcon --output-partial-info-plist "$ICON"
/usr/libexec/PlistBuddy -c "Merge $ICON" "$APP/Info.plist"

cp "$ROOT_DIR/browser/Helper/Info.plist" "$APPEX/Info.plist"
plutil -insert CFBundleIdentifier -string io.github.nikofreelife.librewolf.Helper "$APPEX/Info.plist"
plutil -insert CFBundleExecutable -string "Reynard Helper" "$APPEX/Info.plist"
plutil -insert CFBundleName -string "Reynard Helper" "$APPEX/Info.plist"
plutil -insert CFBundleDisplayName -string "LibreWolf Helper" "$APPEX/Info.plist"
plutil -insert CFBundlePackageType -string 'XPC!' "$APPEX/Info.plist"
plutil -insert CFBundleShortVersionString -string 2.0.0 "$APPEX/Info.plist"
plutil -insert CFBundleVersion -string 1 "$APPEX/Info.plist"
plutil -insert CFBundleInfoDictionaryVersion -string 6.0 "$APPEX/Info.plist"
plutil -insert UIDeviceFamily -json '[1,2]' "$APPEX/Info.plist"
add_platform "$APPEX/Info.plist"

# The folder is not a real framework, so give it the little a bundle needs.
FRAMEWORK="$FRAMEWORKS/GeckoView.framework"
echo 'int librewolf_engine_files;' | "${CLANG[@]}" -x c - -dynamiclib \
	-install_name @rpath/GeckoView.framework/GeckoView -o "$FRAMEWORK/GeckoView"
plutil -create xml1 "$FRAMEWORK/Info.plist"
plutil -insert CFBundleIdentifier -string io.github.nikofreelife.librewolf.engine "$FRAMEWORK/Info.plist"
plutil -insert CFBundleExecutable -string GeckoView "$FRAMEWORK/Info.plist"
plutil -insert CFBundleName -string GeckoView "$FRAMEWORK/Info.plist"
plutil -insert CFBundlePackageType -string FMWK "$FRAMEWORK/Info.plist"
plutil -insert CFBundleShortVersionString -string 2.0.0 "$FRAMEWORK/Info.plist"
plutil -insert CFBundleVersion -string 1 "$FRAMEWORK/Info.plist"
add_platform "$FRAMEWORK/Info.plist"

for file in "$FRAMEWORKS/XUL" "$FRAMEWORKS"/*.dylib "$FRAMEWORK" "$APPEX" "$APP"; do
	codesign --force --sign - "$file"
done

echo "Built $APP"
