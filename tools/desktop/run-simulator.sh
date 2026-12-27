#!/bin/bash
# Installs the app on a fresh iPad simulator, starts it and takes screenshots.
#
#   run-simulator.sh <LibreWolf.app> <output folder>

set -euo pipefail

APP="$1"
OUT="$2"
BUNDLE_ID=io.github.nikofreelife.librewolf

mkdir -p "$OUT"

xcrun simctl list runtimes
# Some runtimes only support a single iPhone, so pick a pair that goes together.
PAIR=$(xcrun simctl list runtimes -j | python3 -c '
import json, sys
best = None
for r in json.load(sys.stdin)["runtimes"]:
    if not r["isAvailable"] or r.get("platform") != "iOS":
        continue
    ipads = [d["identifier"] for d in r.get("supportedDeviceTypes", []) if "iPad" in d["name"]]
    pros = [d for d in ipads if "iPad-Pro" in d]
    if ipads:
        pair = ([int(n) for n in r["version"].split(".")], (pros or ipads)[-1], r["identifier"])
        best = max(best, pair) if best else pair
if not best:
    sys.exit("No installed simulator runtime supports an iPad")
print(best[1], best[2])')
read -r TYPE RUNTIME <<< "$PAIR"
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
