#!/bin/bash

readonly NATIVE_BUNDLE_ID=org.paperplane.native
readonly NATIVE_CACHE="$IOS_SCRATCH/native-cache"
readonly COMPARE_RESULTS="$IOS_SCRATCH/compare"
readonly COMPARED_LIST="$REPO_ROOT/Scripts/ios-programs/compared.json"
readonly NATIVE_SHIM="$REPO_ROOT/Scripts/ios-native/NativeHost.swift"
readonly NATIVE_DRIVER="$REPO_ROOT/Sources/IOSDriver/IOSDriver.swift"
readonly FRAME_DEADLINE=40
compare_failures=0
compared_same=0

note_compare_failure() {
    echo "FAIL $*" | tee -a "$COMPARE_RESULTS/summary.txt"
    compare_failures=$((compare_failures + 1))
}

native_binary_key() {
    {
        cat "$1" "$NATIVE_SHIM" "$NATIVE_DRIVER"
        echo "module program"
        xcrun swiftc --version 2>&1
        xcrun --sdk iphonesimulator --show-sdk-build-version
        minimum_ios
    } | shasum -a 256 | cut -c1-32
}

environment_key() {
    {
        xcrun --sdk iphonesimulator --show-sdk-build-version
        simctl list runtimes | grep -F "$IOS_RUNTIME "
        echo "$IOS_DEVICE_NAME"
        simctl spawn "$DEVICE" defaults read -g AppleLocale 2>/dev/null || echo default-locale
        readlink /etc/localtime
    } | shasum -a 256 | cut -c1-16
}

build_native_app() {
    local program=$1 directory=$2
    if [ -x "$directory/PaperPlaneNative.app/PaperPlaneNative" ]; then
        return 0
    fi
    local staging="$directory.staging"
    rm -rf "$staging"
    mkdir -p "$staging/PaperPlaneNative.app"
    cp "$program" "$staging/program.swift"
    local sdk
    sdk=$(xcrun --sdk iphonesimulator --show-sdk-path)
    if ! (cd "$staging" && deadline 300 xcrun swiftc -swift-version 6 -target "arm64-apple-ios$(minimum_ios)-simulator" -sdk "$sdk" \
        -module-name program program.swift "$NATIVE_SHIM" "$NATIVE_DRIVER" -o PaperPlaneNative.app/PaperPlaneNative > build.log 2>&1); then
        cp "$staging/build.log" "$COMPARE_RESULTS/build-failure-$(basename "$program" .swift).log"
        rm -rf "$staging"
        return 1
    fi
    write_info_plist "$staging/PaperPlaneNative.app/Info.plist"
    sed -i '' -e "s/<string>PaperPlaneHost<\/string>/<string>PaperPlaneNative<\/string>/g" -e "s/$BUNDLE_ID/$NATIVE_BUNDLE_ID/" "$staging/PaperPlaneNative.app/Info.plist"
    codesign --force --sign - "$staging/PaperPlaneNative.app" >/dev/null 2>&1
    rm -rf "$directory"
    mv "$staging" "$directory"
}

wait_for_line() {
    local file=$1 line=$2 seconds=$3
    local waited=0
    while [ "$waited" -lt $((seconds * 20)) ]; do
        if [ -f "$file" ] && grep -qxF "$line" "$file"; then
            return 0
        fi
        sleep 0.05
        waited=$((waited + 1))
    done
    return 1
}

wait_for_frame_or_end() {
    local file=$1 frame=$2
    local waited=0
    while [ "$waited" -lt $((FRAME_DEADLINE * 20)) ]; do
        if [ -f "$file" ]; then
            grep -qxF "frame $frame" "$file" && return 0
            grep -qxF "steps done" "$file" && return 1
        fi
        sleep 0.05
        waited=$((waited + 1))
    done
    return 1
}

settled_screenshot() {
    local target=$1 previous="$1.previous.png" tries=0
    simctl io "$DEVICE" screenshot "$previous" >/dev/null 2>&1
    while [ "$tries" -lt 20 ]; do
        sleep 0.25
        simctl io "$DEVICE" screenshot "$target" >/dev/null 2>&1
        if "$PAPERPLANE" compare-images "$previous" "$target" 0 >/dev/null 2>&1; then
            break
        fi
        mv "$target" "$previous"
        tries=$((tries + 1))
    done
    rm -f "$previous"
}

capture_frames() {
    local bundle=$1 output=$2 steps=$3
    shift 3
    local data
    data=$(container_of "$bundle")
    local results="$data/Documents/results/compare"
    rm -rf "$results" "$output"
    mkdir -p "$output" "$results"
    (
        export SIMCTL_CHILD_PAPER_PLANE_STEPS="$steps" SIMCTL_CHILD_PAPER_PLANE_RESULTS=results/compare
        for assignment in "$@"; do
            export "${assignment?}"
        done
        deadline "$SIMCTL_DEADLINE" xcrun simctl launch --terminate-running-process \
            --stdout="$output/stdout.txt" --stderr="$output/stderr.txt" "$DEVICE" "$bundle" >/dev/null
    )
    local frame=0
    while wait_for_frame_or_end "$results/driver.txt" "$frame"; do
        settled_screenshot "$output/$frame.png"
        touch "$results/shot-$frame"
        frame=$((frame + 1))
    done
    if [ "$bundle" = "$BUNDLE_ID" ]; then
        wait_for_line "$results/log.txt" done 20 || true
        cp "$results/output.txt" "$output/output.txt" 2>/dev/null || : > "$output/output.txt"
        cp "$results/log.txt" "$output/log.txt" 2>/dev/null || true
    else
        sleep 0.3
        cp "$output/stdout.txt" "$output/output.txt"
    fi
    cp "$results/driver.txt" "$output/driver.txt" 2>/dev/null || true
    simctl terminate "$DEVICE" "$bundle" >/dev/null 2>&1 || true
    echo "$frame" > "$output/frames"
}

container_of() {
    simctl get_app_container "$DEVICE" "$1" data
}

native_frames() {
    local file=$1 steps=$2 environment=$3
    local key
    key=$(native_binary_key "$REPO_ROOT/$file")
    local directory="$NATIVE_CACHE/$key"
    local steps_key
    steps_key=$(echo "$steps" | shasum -a 256 | cut -c1-12)
    local results="$directory/results-$environment-$steps_key"
    if [ -f "$results/complete" ]; then
        echo "$results"
        return 0
    fi
    build_native_app "$REPO_ROOT/$file" "$directory" || return 1
    simctl install "$DEVICE" "$directory/PaperPlaneNative.app" || return 1
    capture_frames "$NATIVE_BUNDLE_ID" "$results" "$steps"
    if is_complete_capture "$results"; then
        touch "$results/complete"
    fi
    echo "$results"
}

is_complete_capture() {
    local results=$1
    [ "$(cat "$results/frames" 2>/dev/null || echo 0)" != 0 ] && ! reports_a_crash "$results/stderr.txt"
}

reports_a_crash() {
    awk '!/^objc\[[0-9]+\]: Class .* is implemented in both / && tolower($0) ~ /fatal error|crash/ { found = 1 } END { exit !found }' "$1" 2>/dev/null
}

engine_frames() {
    local file=$1 steps=$2 output=$3 turns=${4:-standard}
    local data
    data=$(container_of "$BUNDLE_ID")
    mkdir -p "$data/Documents/programs"
    cp "$REPO_ROOT/$file" "$data/Documents/programs/compare.swift"
    capture_frames "$BUNDLE_ID" "$output" "$steps" SIMCTL_CHILD_PAPER_PLANE_MODE=view SIMCTL_CHILD_PAPER_PLANE_PROGRAM=programs/compare.swift \
        SIMCTL_CHILD_PAPER_PLANE_LAZY_ROW_TURNS="${PAPER_PLANE_IOS_LAZY_ROW_TURNS:-$turns}"
}

readonly GLASS_NOISE_PIXELS=16

is_glass_noise() {
    local count
    count=$(echo "$1" | sed -n 's/^\([0-9]*\) pixels differ.*/\1/p')
    [ -n "$count" ] && [ "$count" -le "$GLASS_NOISE_PIXELS" ]
}

is_in_noise_band() {
    local verdict=$1 frame=$2 bands=$3 top bottom band
    top=$(echo "$verdict" | sed -n 's/.* y \([0-9]*\)-\([0-9]*\).*/\1/p')
    bottom=$(echo "$verdict" | sed -n 's/.* y \([0-9]*\)-\([0-9]*\).*/\2/p')
    [ -n "$top" ] && [ -n "$bottom" ] || return 1
    for band in $(echo "$bands" | tr -d '[]" ' | tr ',' ' '); do
        IFS=: read -r band_frame band_top band_bottom <<< "$band"
        if [ "$band_frame" = "$frame" ] && [ "$top" -ge "$band_top" ] && [ "$bottom" -le "$band_bottom" ]; then
            return 0
        fi
    done
    return 1
}

compare_program() {
    local file=$1 steps=$2 environment=$3 bands=${4:-[]} turns=${5:-standard}
    local name
    name=$(echo "${file#Conformance/}" | sed 's|/|__|g; s|\.swift$||')
    local native engine="$COMPARE_RESULTS/$name/engine"
    if ! native=$(native_frames "$file" "$steps" "$environment"); then
        note_compare_failure "$file: the swiftc build failed, see $COMPARE_RESULTS"
        return
    fi
    engine_frames "$file" "$steps" "$engine" "$turns"
    rm -rf "$COMPARE_RESULTS/$name/native"
    cp -R "$native" "$COMPARE_RESULTS/$name/native"
    local native_count engine_count
    native_count=$(cat "$native/frames")
    engine_count=$(cat "$engine/frames")
    local problems=""
    if [ "$native_count" = 0 ] || [ "$native_count" != "$engine_count" ]; then
        problems="$problems frames: swiftc $native_count, engine $engine_count;"
    fi
    if grep -q '^failure\|^rejected' "$engine/log.txt" 2>/dev/null; then
        problems="$problems engine: $(grep '^failure\|^rejected' "$engine/log.txt" | head -1 || true);"
    fi
    if ! cmp -s "$native/driver.txt" "$engine/driver.txt"; then
        problems="$problems steps reached different controls: $( (diff "$native/driver.txt" "$engine/driver.txt" || true) | grep '^[<>]' | head -2 | tr '\n' ' ' || true);"
    fi
    if ! cmp -s <(grep -v '^Charts: ' "$native/output.txt") "$engine/output.txt"; then
        problems="$problems output differs;"
    fi
    local frame=0 verdict noise=""
    while [ "$frame" -lt "$native_count" ] && [ "$frame" -lt "$engine_count" ]; do
        if ! verdict=$("$PAPERPLANE" compare-images "$native/$frame.png" "$engine/$frame.png" 0 2>&1); then
            if is_glass_noise "$verdict"; then
                noise="$noise frame $frame: $verdict;"
            elif is_in_noise_band "$verdict" "$frame" "$bands"; then
                noise="$noise frame $frame, in a band where the swiftc build differs between runs: $verdict;"
            else
                problems="$problems frame $frame: $verdict;"
            fi
        fi
        frame=$((frame + 1))
    done
    if [ -z "$problems" ]; then
        compared_same=$((compared_same + 1))
        echo "same $file ($native_count frames)${noise:+, within noise:$noise}" >> "$COMPARE_RESULTS/summary.txt"
    else
        note_compare_failure "$file:$problems see $COMPARE_RESULTS/$name"
    fi
}

override_status_bar() {
    simctl status_bar "$DEVICE" override --time "9:41" --dataNetwork wifi --wifiMode active --wifiBars 3 \
        --cellularMode notSupported --batteryState charged --batteryLevel 100 >/dev/null 2>&1 || true
    simctl ui "$DEVICE" appearance light >/dev/null 2>&1 || true
}

compare_with_swiftc() {
    mkdir -p "$COMPARE_RESULTS" "$NATIVE_CACHE"
    : > "$COMPARE_RESULTS/summary.txt"
    override_status_bar
    local environment index file steps bands turns
    environment=$(environment_key)
    index=0
    while file=$(plutil -extract "$index.file" raw -o - "$COMPARED_LIST" 2>/dev/null); do
        steps=$(plutil -extract "$index.steps" json -o - "$COMPARED_LIST" 2>/dev/null || echo "[]")
        bands=$(plutil -extract "$index.noiseBands" json -o - "$COMPARED_LIST" 2>/dev/null || echo "[]")
        turns=$(plutil -extract "$index.lazyRowTurns" raw -o - "$COMPARED_LIST" 2>/dev/null || echo standard)
        index=$((index + 1))
        if [ -n "${PAPER_PLANE_IOS_ONLY:-}" ] && ! echo "$file" | grep -qE "$(echo "$PAPER_PLANE_IOS_ONLY" | tr ',' '|')"; then
            continue
        fi
        compare_program "$file" "$steps" "$environment" "$bands" "$turns"
    done
    echo "Compared with swiftc: $compared_same same, $compare_failures different; details in $COMPARE_RESULTS/summary.txt" | tee -a "$COMPARE_RESULTS/summary.txt"
}

readonly LINKS_PROGRAM="Scripts/ios-programs/links/links-in-every-container.swift"
readonly LINKS_STEPS='[{"element": "Root link"}, {"element": "Bar link"}, {"element": "Push"}, {"element": "Pushed link"}, {"element": "Back"}, {"element": "Open sheet"}, {"element": "Sheet link"}, {"element": "Close sheet"}, {"element": "Open popover"}, {"element": "Popover link"}, {"element": "Close popover"}, {"element": "Open cover"}, {"element": "Cover link"}, {"element": "Close cover"}]'
readonly LINKS_EXPECTED="root toolbar pushed sheet popover cover"

check_links_stay_in_the_program() {
    local output="$COMPARE_RESULTS/links"
    engine_frames "$LINKS_PROGRAM" "$LINKS_STEPS" "$output"
    local handed
    handed=$(sed -n 's|^link handed to the host: https://example.com/||p' "$output/log.txt" 2>/dev/null | tr '\n' ' ' | sed 's/ $//')
    if [ "$handed" = "$LINKS_EXPECTED" ] && grep -qx "steps done" "$output/driver.txt"; then
        echo "links stay in the program: every Link reached the host's handler ($handed)" >> "$COMPARE_RESULTS/summary.txt"
    else
        note_compare_failure "$LINKS_PROGRAM: links handed to the host were '$handed', expected '$LINKS_EXPECTED'; see $output"
    fi
}
