#!/bin/bash
set -euo pipefail
source "$(dirname "$0")/../../../../Scripts/ios-common.sh"

if [ $# -lt 1 ]; then
    echo "usage: Benchmarks/experiments/lazy-rows/probe/run-probe.sh <mode>..." >&2
    exit 2
fi

readonly SEMANTICS_BUNDLE_ID=org.paperplane.wrapperprobe
readonly SOURCE="$REPO_ROOT/Benchmarks/experiments/lazy-rows/probe/wrapper-ios.swift"
readonly WORK="$IOS_SCRATCH/wrapper-probe"
readonly SEMANTICS_APP="$WORK/LazyRows.app"
readonly RUN_DEADLINE=${LAZY_ROWS_DEADLINE:-240}

build_semantics_app() {
    local key
    key=$({ cat "$SOURCE"; xcrun swiftc --version 2>&1; xcrun --sdk iphonesimulator --show-sdk-build-version; } | shasum -a 256 | cut -c1-32)
    if [ -x "$SEMANTICS_APP/LazyRows" ] && [ "$(cat "$WORK/key" 2>/dev/null)" = "$key" ]; then
        return 0
    fi
    rm -rf "$SEMANTICS_APP"
    mkdir -p "$SEMANTICS_APP"
    deadline 300 xcrun swiftc -O -parse-as-library -swift-version 6 \
        -target "arm64-apple-ios$(minimum_ios)-simulator" -sdk "$(xcrun --sdk iphonesimulator --show-sdk-path)" \
        "$SOURCE" -o "$SEMANTICS_APP/LazyRows" >&2
    write_info_plist "$SEMANTICS_APP/Info.plist"
    sed -i '' -e "s/<string>PaperPlaneHost<\/string>/<string>LazyRows<\/string>/g" -e "s/$BUNDLE_ID/$SEMANTICS_BUNDLE_ID/" "$SEMANTICS_APP/Info.plist"
    codesign --force --sign - "$SEMANTICS_APP" >/dev/null 2>&1
    echo "$key" > "$WORK/key"
}

run_semantics() {
    local output="$WORK/output.txt"
    rm -f "$output" "$WORK/stderr.txt"
    simctl launch --terminate-running-process --stdout="$output" --stderr="$WORK/stderr.txt" \
        "$DEVICE" "$SEMANTICS_BUNDLE_ID" "$@" >/dev/null
    local waited=0
    while [ "$waited" -lt $((RUN_DEADLINE * 10)) ]; do
        if [ -f "$output" ] && grep -qx ready "$output" && [ ! -f "$WORK/shot-$1.png" ]; then
            simctl io "$DEVICE" screenshot "$WORK/shot-$1.png" >/dev/null 2>&1 || true
        fi
        if [ -f "$output" ] && grep -qx done "$output"; then
            break
        fi
        sleep 0.1
        waited=$((waited + 1))
    done
    simctl terminate "$DEVICE" "$SEMANTICS_BUNDLE_ID" >/dev/null 2>&1 || true
    cat "$output"
    grep -qx done "$output"
}

mkdir -p "$WORK"
trap shutdown_if_booted_by_us EXIT
build_semantics_app
find_device
boot_device
simctl install "$DEVICE" "$SEMANTICS_APP"
for mode in "$@"; do rm -f "$WORK/shot-$mode.png"; echo "mode $mode"; run_semantics "$mode"; done
