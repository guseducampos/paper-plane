#!/bin/bash
set -euo pipefail
source "$(dirname "$0")/../../../Scripts/ios-common.sh"

if [ $# -lt 1 ]; then
    echo "usage: Benchmarks/experiments/lifecycle-updates/run-ios.sh <mode> [options...]" >&2
    exit 2
fi

readonly PROBE_BUNDLE_ID=org.paperplane.lifecycleprobe
readonly SOURCE="$REPO_ROOT/Benchmarks/experiments/lifecycle-updates/compiled.swift"
readonly WORK="$IOS_SCRATCH/lifecycle-updates"
readonly PROBE_APP="$WORK/LifecycleProbe.app"
readonly RUN_DEADLINE=${LIFECYCLE_DEADLINE:-60}

build_probe_app() {
    local key
    key=$({ cat "$SOURCE"; xcrun swiftc --version 2>&1; xcrun --sdk iphonesimulator --show-sdk-build-version; } | shasum -a 256 | cut -c1-32)
    if [ -x "$PROBE_APP/LifecycleProbe" ] && [ "$(cat "$WORK/key" 2>/dev/null)" = "$key" ]; then
        return 0
    fi
    rm -rf "$PROBE_APP"
    mkdir -p "$PROBE_APP"
    deadline 300 xcrun swiftc -O -parse-as-library -swift-version 6 \
        -target "arm64-apple-ios$(minimum_ios)-simulator" -sdk "$(xcrun --sdk iphonesimulator --show-sdk-path)" \
        "$SOURCE" -o "$PROBE_APP/LifecycleProbe" >&2
    write_info_plist "$PROBE_APP/Info.plist"
    sed -i '' -e "s/<string>PaperPlaneHost<\/string>/<string>LifecycleProbe<\/string>/g" -e "s/$BUNDLE_ID/$PROBE_BUNDLE_ID/" "$PROBE_APP/Info.plist"
    codesign --force --sign - "$PROBE_APP" >/dev/null 2>&1
    echo "$key" > "$WORK/key"
}

run_probe() {
    local output="$WORK/output.txt"
    rm -f "$output" "$WORK/stderr.txt"
    simctl launch --terminate-running-process --stdout="$output" --stderr="$WORK/stderr.txt" \
        "$DEVICE" "$PROBE_BUNDLE_ID" "$@" >/dev/null
    local waited=0
    while [ "$waited" -lt $((RUN_DEADLINE * 10)) ]; do
        if [ -f "$output" ] && grep -qx done "$output"; then
            break
        fi
        sleep 0.1
        waited=$((waited + 1))
    done
    simctl terminate "$DEVICE" "$PROBE_BUNDLE_ID" >/dev/null 2>&1 || true
    cat "$output"
    grep -qx done "$output"
}

mkdir -p "$WORK"
trap shutdown_if_booted_by_us EXIT
build_probe_app
find_device
boot_device
simctl install "$DEVICE" "$PROBE_APP"
run_probe "$@"
