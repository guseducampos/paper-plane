#!/bin/bash
set -euo pipefail

REPO_ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
readonly REPO_ROOT
source "$REPO_ROOT/Scripts/swiftsyntax-mode.sh" "$REPO_ROOT"
readonly BUNDLE_ID=org.paperplane.showcase
readonly IOS_SCRATCH="$REPO_ROOT/.build/ios"
readonly IOS_CONFIGURATION=${PAPER_PLANE_IOS_CONFIGURATION:-release}
readonly IOS_DEVICE_NAME=${PAPER_PLANE_IOS_DEVICE:-iPhone 17}
readonly IOS_RUNTIME=${PAPER_PLANE_IOS_RUNTIME:-iOS 27.2}
readonly APP="$IOS_SCRATCH/PaperPlaneShowcase.app"

minimum_ios() {
    sed -n 's/^let minimumIOSVersion = "\(.*\)"$/\1/p' "$REPO_ROOT/Package.swift"
}

simulator_sdk_version() {
    xcrun --sdk iphonesimulator --show-sdk-version
}

select_device() {
    awk -v header="-- $1 --" '/^--/ { inside = ($0 == header); next } inside' \
        | { grep -F "    $2 (" || true; } | head -1 | sed -E 's/.*\(([0-9A-F-]{36})\).*/\1/'
}

find_or_boot_device() {
    local booted
    booted=$(xcrun simctl list devices booted | grep -E 'iPhone.*\([0-9A-F-]{36}\) \(Booted\)' | head -1 | sed -E 's/.*\(([0-9A-F-]{36})\).*/\1/' || true)
    if [ -n "$booted" ]; then
        echo "$booted"
        return
    fi
    local device
    device=$(xcrun simctl list devices available | select_device "$IOS_RUNTIME" "$IOS_DEVICE_NAME")
    if [ -z "$device" ]; then
        echo "no booted iPhone simulator and no $IOS_DEVICE_NAME on $IOS_RUNTIME; this script never creates or downloads one" >&2
        return 1
    fi
    xcrun simctl boot "$device"
    xcrun simctl bootstatus "$device" -b >/dev/null
    echo "$device"
}

build_app() {
    local sdk
    sdk=$(xcrun --sdk iphonesimulator --show-sdk-path)
    swift build --package-path "$REPO_ROOT" --scratch-path "$IOS_SCRATCH" -c "$IOS_CONFIGURATION" \
        --triple "arm64-apple-ios$(minimum_ios)-simulator" --sdk "$sdk" --product PaperPlaneShowcase \
        -Xlinker -platform_version -Xlinker ios-simulator -Xlinker "$(minimum_ios)" -Xlinker "$(simulator_sdk_version)"

    local products
    products=$(swift build --package-path "$REPO_ROOT" --scratch-path "$IOS_SCRATCH" -c "$IOS_CONFIGURATION" \
        --triple "arm64-apple-ios$(minimum_ios)-simulator" --sdk "$sdk" --show-bin-path)

    rm -rf "$APP"
    mkdir -p "$APP/Examples"
    cp "$products/PaperPlaneShowcase" "$APP/PaperPlaneShowcase"
    cp "$REPO_ROOT"/Examples/ios/*.swift "$APP/Examples/"

    cat > "$APP/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key><string>PaperPlaneShowcase</string>
    <key>CFBundleIdentifier</key><string>$BUNDLE_ID</string>
    <key>CFBundleName</key><string>Paper Plane</string>
    <key>CFBundleDisplayName</key><string>Paper Plane</string>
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

    codesign --force --sign - "$APP" >/dev/null 2>&1
}

build_app
DEVICE=$(find_or_boot_device)
xcrun simctl install "$DEVICE" "$APP"
SIMULATOR_APP="$(xcode-select -p)/Applications/Simulator.app"
if [ -d "$SIMULATOR_APP" ]; then
    open -a "$SIMULATOR_APP" --args -CurrentDeviceUDID "$DEVICE" || true
fi
xcrun simctl launch --terminate-running-process "$DEVICE" "$BUNDLE_ID"
echo "Launched PaperPlaneShowcase on simulator $DEVICE"
