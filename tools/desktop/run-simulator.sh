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

photo() {
	xcrun simctl io "$DEVICE" screenshot "$OUT/$1.png" > /dev/null 2>&1 || true
}

# Prints which browser script is running, into the app's own output, and the
# native call stack of the main thread.
where_is_it() {
	timeout_after 100 lldb --batch -p "$PID" \
		-o "expression --unwind-on-error true -- (void)DumpJSStack()" -o "thread backtrace -c 40" -o "detach" \
		> "$OUT/$1.txt" 2>&1 || true
}

# macOS has no timeout command.
timeout_after() {
	perl -e 'alarm shift; exec @ARGV' "$@"
}

# start_app <name>: starts the app and waits for its window.
start_app() {
	local name="$1" started waited looked=0
	shift
	started=$(date +%s)
	PID=$(SIMCTL_CHILD_MOZ_LOG="nsHttp:3,timestamp" SIMCTL_CHILD_MOZ_LOG_FILE="$PWD/$OUT/$name-network" \
		xcrun simctl launch --terminate-running-process \
		--stdout="$PWD/$OUT/$name-stdout.log" --stderr="$PWD/$OUT/$name-stderr.log" \
		"$DEVICE" "$BUNDLE_ID" "$@" | awk '{print $NF}')
	echo "$name: process $PID"
	while :; do
		waited=$(($(date +%s) - started))
		if grep -q '\[host\] window' "$OUT/$name-stderr.log" 2>/dev/null; then
			echo "RESULT $name: window after $waited seconds"
			break
		fi
		if [ "$waited" -gt 420 ]; then
			echo "RESULT $name: no window after $waited seconds"
			break
		fi
		if [ "$waited" -gt 25 ] && [ "$looked" -lt 2 ]; then
			looked=$((looked + 1))
			where_is_it "$name-waiting-$looked"
		fi
		sleep 1
	done
}

start_app first -marionette "https://example.com/"
sleep 25
photo 0-first-start
where_is_it first-after-window
python3 "$(dirname "$0")/drive-ui.py" "$DEVICE" "$OUT" || echo "UI RESULT: the remote control did not work"
photo 98-after-test

# A second start shows whether only a brand new profile is slow.
xcrun simctl terminate "$DEVICE" "$BUNDLE_ID" || true
start_app second "https://example.com/"
sleep 25
photo 99-second-start

if xcrun simctl spawn "$DEVICE" launchctl list | grep -q "$BUNDLE_ID"; then
	echo "RESULT: still running"
	STATUS=0
else
	echo "RESULT: it quit or crashed"
	STATUS=1
fi

kill "$LOG_PID" || true
cp "$HOME/Library/Logs/DiagnosticReports/"*{LibreWolf,Reynard}* "$OUT/" 2>/dev/null || true
tail -n 60 "$OUT"/*-stderr.log || true
grep -hE "^[0-9#].*(@|\(|\[)" "$OUT/first-stdout.log" | head -80 || true
rm -f "$OUT"/*network*child*
exit "$STATUS"
