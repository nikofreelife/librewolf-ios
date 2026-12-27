#!/bin/bash
# Installs the app on a fresh iPad simulator, starts it and takes screenshots.
#
#   run-simulator.sh <LibreWolf.app> <output folder>

set -euo pipefail

APP="$1"
OUT="$2"
BUNDLE_ID=io.github.nikofreelife.librewolf

mkdir -p "$OUT"

RUNTIME=$(xcrun simctl list runtimes -j | python3 -c '
import json, sys
found = [r for r in json.load(sys.stdin)["runtimes"] if r["isAvailable"] and r["platform"] == "iOS"]
print(max(found, key=lambda r: [int(n) for n in r["version"].split(".")])["identifier"])')
TYPE=$(xcrun simctl list devicetypes -j | python3 -c '
import json, sys
found = [d["identifier"] for d in json.load(sys.stdin)["devicetypes"] if "iPad-Pro" in d["identifier"] or "iPad Pro" in d["name"]]
print(found[-1])')
echo "Using $TYPE with $RUNTIME"

DEVICE=$(xcrun simctl create LibreWolfTest "$TYPE" "$RUNTIME")
trap 'xcrun simctl shutdown "$DEVICE" || true; xcrun simctl delete "$DEVICE" || true' EXIT
xcrun simctl bootstatus "$DEVICE" -b
xcrun simctl install "$DEVICE" "$APP"

xcrun simctl spawn "$DEVICE" log stream --style compact \
	--predicate 'process CONTAINS "LibreWolf" OR process CONTAINS "Reynard Helper"' > "$OUT/system.log" 2>&1 &
LOG_PID=$!

xcrun simctl launch --terminate-running-process \
	--stdout="$PWD/$OUT/stdout.log" --stderr="$PWD/$OUT/stderr.log" \
	"$DEVICE" "$BUNDLE_ID" "https://example.com/"

for seconds in 10 20 30 30; do
	sleep "$seconds"
	xcrun simctl io "$DEVICE" screenshot "$OUT/$(date +%H%M%S).png"
done

if xcrun simctl spawn "$DEVICE" launchctl list | grep -q "$BUNDLE_ID"; then
	echo "RESULT: still running"
	STATUS=0
else
	echo "RESULT: it quit or crashed"
	STATUS=1
fi

kill "$LOG_PID" || true
cp "$HOME/Library/Logs/DiagnosticReports/"*{LibreWolf,Reynard}* "$OUT/" 2>/dev/null || true
tail -80 "$OUT/stderr.log" || true
exit "$STATUS"
