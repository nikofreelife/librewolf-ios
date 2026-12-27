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

LAUNCHED=$(date +%s)
PID=$(xcrun simctl launch --terminate-running-process \
	--stdout="$PWD/$OUT/stdout.log" --stderr="$PWD/$OUT/stderr.log" \
	"$DEVICE" "$BUNDLE_ID" -marionette "https://example.com/" | awk '{print $NF}')
echo "Started as process $PID"

# Record what the app is busy with until its window appears.
for number in 1 2 3 4 5 6 7 8; do
	if grep -q '\[host\] window' "$OUT/stderr.log" 2>/dev/null; then
		break
	fi
	sample "$PID" 3 -mayDie -file "$OUT/busy-$number.txt" > /dev/null 2>&1 || true
	sleep 12
done
echo "Window check ended $(($(date +%s) - LAUNCHED)) seconds after the start"

python3 "$(dirname "$0")/drive-ui.py" "$DEVICE" "$OUT" || echo "UI RESULT: the remote control did not work"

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
