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

# Shows whether the Mac itself is short of memory or busy, which stalls the app
# in ways a real iPad would not.
machine() {
	echo "MACHINE $1: load $(sysctl -n vm.loadavg), $(sysctl -n vm.swapusage)"
	vm_stat | grep -E 'Pages free|Pageins|Swapins|Swapouts|occupied by compressor' | tr -s ' ' | paste -sd';' -
	if [ -n "${PID:-}" ]; then
		top -l 1 -pid "$PID" -stats pid,cpu,time,mem,faults,pageins,state | tail -n 1 || true
	fi
}

# A simulator that has just started is busy setting itself up for minutes.
settle() {
	local started load
	started=$(date +%s)
	# The Mac's own file indexing competes with the simulator for the disk.
	sudo -n mdutil -a -i off > /dev/null 2>&1 || true
	machine "before settling"
	while [ $(($(date +%s) - started)) -lt 900 ]; do
		load=$(sysctl -n vm.loadavg | awk '{print ($2 < 15) ? "calm" : "busy"}')
		[ "$load" = calm ] && break
		sleep 10
	done
	machine "after settling $(($(date +%s) - started)) seconds"
}

# start_app <name>: starts the app and waits for its window.
start_app() {
	local name="$1" started waited looked=0
	PID=
	shift
	started=$(date +%s)
	# The remote control may only touch the interface itself with this set.
	PID=$(SIMCTL_CHILD_MOZ_REMOTE_ALLOW_SYSTEM_ACCESS=1 xcrun simctl launch --terminate-running-process \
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
		if [ $((waited / 20)) -gt "$looked" ]; then
			looked=$((waited / 20))
			machine "$name $waited seconds"
		fi
		sleep 1
	done
}

settle
# Read the engine once, so that the first start does not wait for the disk.
cat "$APP"/Frameworks/* > /dev/null 2>&1 || true

start_app first "https://example.com/"
sleep 30
machine "first after its window"
photo 0-first-start

# The second start shows whether only a brand new profile is slow.
xcrun simctl terminate "$DEVICE" "$BUNDLE_ID" || true
start_app second -marionette "https://example.com/"
sleep 25
photo 0-second-start
python3 "$(dirname "$0")/drive-ui.py" "$DEVICE" "$OUT" || echo "UI RESULT: the remote control did not work"
machine "after the test"
photo 99-after-test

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
grep -h "^WATCH" "$OUT"/*-stdout.log || true
exit "$STATUS"
