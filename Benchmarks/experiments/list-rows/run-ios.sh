#!/bin/bash
set -euo pipefail
source "$(dirname "$0")/../../../Scripts/ios-common.sh"

if [ $# -lt 1 ]; then
    echo "usage: Benchmarks/experiments/list-rows/run-ios.sh <layout> [wrap] [rows] [options...]" >&2
    exit 2
fi

readonly ROWS_BUNDLE_ID=org.paperplane.listrows
readonly SOURCE="$REPO_ROOT/Benchmarks/experiments/list-rows/rows.swift"
readonly WORK="$IOS_SCRATCH/list-rows"
readonly ROWS_APP="$WORK/ListRows.app"
readonly RUN_DEADLINE=${LIST_ROWS_DEADLINE:-300}
readonly SHOTS=${LIST_ROWS_SHOTS:-$WORK/shots}

build_rows_app() {
    local key
    key=$({ cat "$SOURCE"; xcrun swiftc --version 2>&1; xcrun --sdk iphonesimulator --show-sdk-build-version; } | shasum -a 256 | cut -c1-32)
    if [ -x "$ROWS_APP/ListRows" ] && [ "$(cat "$WORK/key" 2>/dev/null)" = "$key" ]; then
        return 0
    fi
    rm -rf "$ROWS_APP"
    mkdir -p "$ROWS_APP"
    deadline 300 xcrun swiftc -O -parse-as-library -swift-version 5 \
        -target "arm64-apple-ios$(minimum_ios)-simulator" -sdk "$(xcrun --sdk iphonesimulator --show-sdk-path)" \
        "$SOURCE" -o "$ROWS_APP/ListRows" >&2
    write_info_plist "$ROWS_APP/Info.plist"
    sed -i '' -e "s/<string>PaperPlaneHost<\/string>/<string>ListRows<\/string>/g" -e "s/$BUNDLE_ID/$ROWS_BUNDLE_ID/" "$ROWS_APP/Info.plist"
    codesign --force --sign - "$ROWS_APP" >/dev/null 2>&1
    echo "$key" > "$WORK/key"
}

run_rows() {
    local output="$WORK/output.txt"
    rm -f "$output" "$WORK/stderr.txt"
    simctl launch --terminate-running-process --stdout="$output" --stderr="$WORK/stderr.txt" \
        "$DEVICE" "$ROWS_BUNDLE_ID" "$@" >/dev/null
    local waited=0
    while [ "$waited" -lt $((RUN_DEADLINE * 10)) ]; do
        if [ -f "$output" ] && grep -qx done "$output"; then
            break
        fi
        sleep 0.1
        waited=$((waited + 1))
    done
    simctl terminate "$DEVICE" "$ROWS_BUNDLE_ID" >/dev/null 2>&1 || true
    cat "$output"
    local container
    container=$(simctl get_app_container "$DEVICE" "$ROWS_BUNDLE_ID" data)
    mkdir -p "$SHOTS"
    cp "$container"/tmp/*.png "$SHOTS"/ 2>/dev/null || true
    rm -f "$container"/tmp/*.png
    grep -qx done "$output"
}

mkdir -p "$WORK"
trap shutdown_if_booted_by_us EXIT
build_rows_app
find_device
boot_device
simctl install "$DEVICE" "$ROWS_APP"
if [ "${LIST_ROWS_BATCH:-}" != "" ]; then
    while IFS= read -r line; do
        [ -z "$line" ] && continue
        echo "### $line"
        read -r -a parts <<< "$line"
        run_rows "${parts[@]}" || echo "### run failed: $line"
    done < "$LIST_ROWS_BATCH"
else
    run_rows "$@"
fi
