#!/bin/bash
set -euo pipefail

REPO_ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
readonly REPO_ROOT
source "$REPO_ROOT/Scripts/swiftsyntax-mode.sh" "$REPO_ROOT"
readonly BUNDLE_ID=org.paperplane.host
readonly IOS_SCRATCH="$REPO_ROOT/.build/ios"
readonly IOS_CONFIGURATION=${PAPER_PLANE_IOS_CONFIGURATION:-release}
readonly IOS_DEVICE_NAME=${PAPER_PLANE_IOS_DEVICE:-iPhone 17}
readonly IOS_RUNTIME=${PAPER_PLANE_IOS_RUNTIME:-iOS 27.2}
readonly SIMCTL_DEADLINE=120
APP="$IOS_SCRATCH/PaperPlaneHost.app"
DEVICE=""
BOOTED_BY_US=0

deadline() {
    local seconds=$1
    shift
    if command -v timeout >/dev/null 2>&1; then
        timeout "$seconds" "$@"
    else
        perl -e 'alarm shift @ARGV; exec @ARGV or exit 127' "$seconds" "$@"
    fi
}

simctl() {
    deadline "$SIMCTL_DEADLINE" xcrun simctl "$@"
}

minimum_ios() {
    sed -n 's/^let minimumIOSVersion = "\(.*\)"$/\1/p' "$REPO_ROOT/Package.swift"
}

simulator_sdk_version() {
    xcrun --sdk iphonesimulator --show-sdk-version
}

recorded_sdk_version() {
    otool -l "$1" | sed -n '/LC_BUILD_VERSION/,/ntools/s/^ *sdk //p' | head -1
}

build_host() {
    local sdk
    sdk=$(xcrun --sdk iphonesimulator --show-sdk-path)
    deadline 900 swift build --package-path "$REPO_ROOT" --scratch-path "$IOS_SCRATCH" -c "$IOS_CONFIGURATION" \
        --triple "arm64-apple-ios$(minimum_ios)-simulator" --sdk "$sdk" --product PaperPlaneHost \
        -Xlinker -platform_version -Xlinker ios-simulator -Xlinker "$(minimum_ios)" -Xlinker "$(simulator_sdk_version)" >&2
    local products
    products=$(swift build --package-path "$REPO_ROOT" --scratch-path "$IOS_SCRATCH" -c "$IOS_CONFIGURATION" \
        --triple "arm64-apple-ios$(minimum_ios)-simulator" --sdk "$sdk" --show-bin-path)
    rm -rf "$APP"
    mkdir -p "$APP"
    cp "$products/PaperPlaneHost" "$APP/PaperPlaneHost"
    if [ "$(recorded_sdk_version "$APP/PaperPlaneHost")" != "$(simulator_sdk_version)" ]; then
        echo "PaperPlaneHost records SDK $(recorded_sdk_version "$APP/PaperPlaneHost") instead of $(simulator_sdk_version), so SwiftUI would give it an older system's behavior than a swiftc build" >&2
        return 1
    fi
    write_info_plist "$APP/Info.plist"
    codesign --force --sign - "$APP" >/dev/null 2>&1
}

write_info_plist() {
    cat > "$1" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key><string>PaperPlaneHost</string>
    <key>CFBundleIdentifier</key><string>$BUNDLE_ID</string>
    <key>CFBundleName</key><string>PaperPlaneHost</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>1.0</string>
    <key>CFBundleVersion</key><string>1</string>
    <key>CFBundleSupportedPlatforms</key><array><string>iPhoneSimulator</string></array>
    <key>MinimumOSVersion</key><string>$(minimum_ios)</string>
    <key>LSRequiresIPhoneOS</key><true/>
    <key>UIDeviceFamily</key><array><integer>1</integer><integer>2</integer></array>
    <key>UILaunchScreen</key><dict/>
    <key>UIApplicationSupportsIndirectInputEvents</key><true/>
</dict>
</plist>
PLIST
}

select_device() {
    awk -v header="-- $1 --" '/^--/ { inside = ($0 == header); next } inside' \
        | { grep -F "    $2 (" || true; } | head -1 | sed -E 's/.*\(([0-9A-F-]{36})\).*/\1/'
}

find_device() {
    DEVICE=$(simctl list devices available | select_device "$IOS_RUNTIME" "$IOS_DEVICE_NAME")
    if [ -z "$DEVICE" ]; then
        echo "no $IOS_DEVICE_NAME on $IOS_RUNTIME; this script never creates or downloads one" >&2
        return 1
    fi
}

boot_device() {
    if simctl list devices booted | grep -q "$DEVICE"; then
        if [ "${PAPER_PLANE_IOS_ALONGSIDE:-0}" = 1 ]; then
            echo "$IOS_DEVICE_NAME is already booted by someone else; PAPER_PLANE_IOS_ALONGSIDE=1 only boots it beside another simulator and never reuses it" >&2
            return 1
        fi
        return
    fi
    local other
    other=$(simctl list devices booted | grep -cE '\([0-9A-F-]{36}\) \(Booted\)' || true)
    if [ "$other" -gt 0 ]; then
        if [ "${PAPER_PLANE_IOS_ALONGSIDE:-0}" != 1 ]; then
            echo "another simulator is booted; shut it down first, or set PAPER_PLANE_IOS_ALONGSIDE=1 to boot $IOS_DEVICE_NAME beside it" >&2
            return 1
        fi
        require_memory_for_second_simulator
    fi
    simctl boot "$DEVICE"
    BOOTED_BY_US=1
    deadline 300 xcrun simctl bootstatus "$DEVICE" -b >/dev/null
}

available_memory_megabytes() {
    vm_stat | awk '/page size of/ {size=$8} /Pages free/ {free=$3} /Pages inactive/ {inactive=$3} /Pages speculative/ {spec=$3} END {printf "%d", (free + inactive + spec) * size / 1048576}'
}

require_memory_for_second_simulator() {
    local available
    available=$(available_memory_megabytes)
    if [ "$available" -lt 1536 ]; then
        echo "only ${available} MB of memory is available, under the 1.5 GB a second simulator needs" >&2
        return 1
    fi
}

shutdown_if_booted_by_us() {
    if [ "$BOOTED_BY_US" = 1 ] && [ -n "$DEVICE" ]; then
        simctl shutdown "$DEVICE" || true
    fi
}

install_host() {
    simctl install "$DEVICE" "$APP"
}

container() {
    simctl get_app_container "$DEVICE" "$BUNDLE_ID" data
}

launch_host() {
    local mode=$1 program=$2 results=$3
    SIMCTL_CHILD_PAPER_PLANE_MODE="$mode" SIMCTL_CHILD_PAPER_PLANE_PROGRAM="$program" SIMCTL_CHILD_PAPER_PLANE_RESULTS="$results" \
        simctl launch --terminate-running-process "$DEVICE" "$BUNDLE_ID" >/dev/null
}

wait_for_done() {
    local log=$1 seconds=$2
    local waited=0
    while [ "$waited" -lt $((seconds * 10)) ]; do
        if [ -f "$log" ] && grep -qx done "$log"; then
            return 0
        fi
        sleep 0.1
        waited=$((waited + 1))
    done
    return 1
}

terminate_host() {
    simctl terminate "$DEVICE" "$BUNDLE_ID" >/dev/null 2>&1 || true
}
