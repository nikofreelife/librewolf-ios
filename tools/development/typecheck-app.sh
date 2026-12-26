#!/bin/bash

# Type-checks the app's Swift code without a built engine. Only three engine
# headers are needed for that, so they are fetched and patched on their own.

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/../.." && pwd)"
WORK_DIR="$(mktemp -d)"
trap 'rm -rf "$WORK_DIR"' EXIT
TAG="$(tr -d '[:space:]' < "$ROOT_DIR/engine/release.txt")"
SDK="$(xcrun --sdk iphoneos --show-sdk-path)"

git init -q "$WORK_DIR/engine"
for header in widget/uikit/GeckoViewSwiftSupport.h widget/uikit/GeckoViewRuntimeSupport.h toolkit/xre/IOSBootstrap.h; do
	mkdir -p "$WORK_DIR/engine/$(dirname "$header")" "$WORK_DIR/include/GeckoView"
	curl -sSf -o "$WORK_DIR/engine/$header" "https://raw.githubusercontent.com/mozilla-firefox/firefox/$TAG/$header" || true
	patch="$ROOT_DIR/patches/$header.patch"
	if [ -f "$patch" ]; then
		git -C "$WORK_DIR/engine" apply --whitespace=nowarn "$patch"
	fi
	cp "$WORK_DIR/engine/$header" "$WORK_DIR/include/GeckoView/"
done

header_flags=()
while IFS= read -r directory; do
	header_flags+=(-Xcc "-I$directory")
done < <(find "$ROOT_DIR/browser/GeckoView" "$ROOT_DIR/browser/Helper" "$ROOT_DIR/browser/Reynard" -name '*.h' -exec dirname {} \; | sort -u)

common=(
	-sdk "$SDK" -target arm64-apple-ios13.0 -swift-version 5
	-default-isolation MainActor
	-enable-upcoming-feature MemberImportVisibility
	-enable-upcoming-feature DisableOutwardActorInference
	-enable-upcoming-feature InferSendableFromCaptures
	-enable-upcoming-feature GlobalActorIsolatedTypesUsability
	-enable-upcoming-feature InferIsolatedConformances
	-enable-upcoming-feature NonisolatedNonsendingByDefault
	-import-objc-header "$ROOT_DIR/browser/Reynard/Bridging/Reynard-Bridging-Header.h"
	-Xcc "-I$WORK_DIR/include" "${header_flags[@]}"
	-suppress-warnings
)
gecko_common=()
skip=0
for flag in "${common[@]}"; do
	[ "$skip" = 1 ] && { skip=0; continue; }
	[ "$flag" = "-default-isolation" ] && { skip=1; continue; }
	gecko_common+=("$flag")
done

find "$ROOT_DIR/browser/GeckoView" -name '*.swift' > "$WORK_DIR/gecko.txt"
echo "$ROOT_DIR/browser/Helper/Helper.swift" >> "$WORK_DIR/gecko.txt"
xargs xcrun swiftc -emit-module -parse-as-library -module-name GeckoView "${gecko_common[@]}" \
	-emit-module-path "$WORK_DIR/GeckoView.swiftmodule" < "$WORK_DIR/gecko.txt"
echo "GeckoView: ok"

find "$ROOT_DIR/browser/Reynard" -name '*.swift' > "$WORK_DIR/app.txt"
sed 's/.*/"&"/' "$WORK_DIR/app.txt" > "$WORK_DIR/app.rsp"
xcrun swiftc -typecheck -module-name Reynard "${common[@]}" -I "$WORK_DIR" \
	-I "$ROOT_DIR/browser/Reynard/ThirdParty/ZIPFoundation" "@$WORK_DIR/app.rsp"
echo "App: ok"
