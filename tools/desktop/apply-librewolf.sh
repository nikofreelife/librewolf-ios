#!/bin/bash
# Turns the patched engine into LibreWolf by running LibreWolf's own build
# recipe from librewolf/source, unchanged. Run it after apply-patches.sh.

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/../.." && pwd)"
SOURCE="$ROOT_DIR/librewolf/source"
ENGINE="$ROOT_DIR/engine"
VERSION="$(sed -E 's/^FIREFOX_//; s/_RELEASE.*//; s/_/./g' "$ENGINE/release.txt" | tr -d '\r\n')"

# The recipe is written for GNU tools; for example, the cp that comes with macOS
# treats "folder/" differently and puts the branding in the wrong place.
if [ "$(uname)" = Darwin ]; then
	brew install coreutils findutils gnu-sed gpatch
	PATH="$(brew --prefix coreutils)/libexec/gnubin:$(brew --prefix findutils)/libexec/gnubin:$(brew --prefix gnu-sed)/libexec/gnubin:$(brew --prefix gpatch)/bin:$PATH"
	export PATH
fi

# It expects LibreWolf's folders next to the engine source. These are copies
# rather than links because the recipe's searches do not follow links.
FOLDERS=(assets l10n patches settings themes)
for name in "${FOLDERS[@]}"; do
	if [ -e "$ENGINE/$name" ]; then
		echo "$ENGINE/$name already exists"
		exit 1
	fi
done
cleanup() {
	for name in "${FOLDERS[@]}"; do rm -rf "${ENGINE:?}/$name"; done
}
trap cleanup EXIT
for name in "${FOLDERS[@]}"; do
	cp -R "$SOURCE/$name" "$ENGINE/$name"
done

cd "$ENGINE/firefox"
# English only for now; the other languages come from a separate repository.
SKIP_FETCHING_LOCALES=1 sh "$SOURCE/scripts/patch.sh" "$VERSION" 1

for file in browser/branding/librewolf/moz.build lw/librewolf.cfg lw/policies.json; do
	if [ ! -f "$file" ]; then
		echo "The LibreWolf recipe did not produce $file"
		exit 1
	fi
done

# The caller writes its own mozconfig.
rm -f mozconfig
