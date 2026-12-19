#!/bin/bash
set -euo pipefail
source "$(dirname "$0")/ios-common.sh"

PACKAGES=()
POSITIONAL=()
while [ $# -gt 0 ]; do
    case "$1" in
        --package)
            if [ $# -lt 2 ]; then
                echo "usage: Scripts/run-ios.sh [--package <dir.paperplane>]... <file.swift> [screenshot.png]" >&2
                exit 2
            fi
            PACKAGES+=("$(cd "$(dirname "$2")" && pwd)/$(basename "$2")")
            shift 2
            ;;
        *)
            POSITIONAL+=("$1")
            shift
            ;;
    esac
done

if [ "${#POSITIONAL[@]}" -lt 1 ]; then
    echo "usage: Scripts/run-ios.sh [--package <dir.paperplane>]... <file.swift> [screenshot.png]" >&2
    exit 2
fi
readonly PROGRAM=$(cd "$(dirname "${POSITIONAL[0]}")" && pwd)/$(basename "${POSITIONAL[0]}")
readonly SCREENSHOT=${POSITIONAL[1]:-$IOS_SCRATCH/screenshots/$(basename "${POSITIONAL[0]}" .swift).png}

trap 'terminate_host; shutdown_if_booted_by_us' EXIT
build_host
find_device
boot_device
install_host
data=$(container)
mkdir -p "$data/Documents/programs" "$(dirname "$SCREENSHOT")"
rm -rf "$data/Documents/results/run" "$data/Documents/packages"
cp "$PROGRAM" "$data/Documents/programs/run.swift"
PACKAGE_ENV=""
if [ "${#PACKAGES[@]}" -gt 0 ]; then
    mkdir -p "$data/Documents/packages"
    for pkg in "${PACKAGES[@]}"; do
        base=$(basename "$pkg")
        cp -R "$pkg" "$data/Documents/packages/$base"
        PACKAGE_ENV="${PACKAGE_ENV:+$PACKAGE_ENV:}packages/$base"
    done
fi
SIMCTL_CHILD_PAPER_PLANE_PACKAGES="$PACKAGE_ENV" launch_host view programs/run.swift results/run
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
