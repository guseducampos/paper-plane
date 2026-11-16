#!/bin/bash
set -euo pipefail
source "$(dirname "$0")/ios-common.sh"

if [ $# -lt 1 ]; then
    echo "usage: Scripts/run-ios.sh <file.swift> [screenshot.png]" >&2
    exit 2
fi
readonly PROGRAM=$(cd "$(dirname "$1")" && pwd)/$(basename "$1")
readonly SCREENSHOT=${2:-$IOS_SCRATCH/screenshots/$(basename "$1" .swift).png}

trap 'terminate_host; shutdown_if_booted_by_us' EXIT
build_host
find_device
boot_device
install_host
data=$(container)
mkdir -p "$data/Documents/programs" "$(dirname "$SCREENSHOT")"
rm -rf "$data/Documents/results/run"
cp "$PROGRAM" "$data/Documents/programs/run.swift"
launch_host view programs/run.swift results/run
if ! wait_for_done "$data/Documents/results/run/log.txt" 30; then
    echo "the host did not finish within 30 seconds" >&2
fi
simctl io "$DEVICE" screenshot "$SCREENSHOT" >/dev/null 2>&1
cat "$data/Documents/results/run/log.txt" 2>/dev/null || true
for name in diagnostics output; do
    if [ -s "$data/Documents/results/run/$name.txt" ]; then
        echo "--- $name"
        cat "$data/Documents/results/run/$name.txt"
    fi
done
echo "screenshot: $SCREENSHOT"
grep -qx settled "$data/Documents/results/run/log.txt" 2>/dev/null
