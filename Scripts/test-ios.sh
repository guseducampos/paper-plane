#!/bin/bash
set -euo pipefail
source "$(dirname "$0")/ios-common.sh"
source "$(dirname "$0")/ios-compare.sh"

readonly RESULTS="$IOS_SCRATCH/test-results"
readonly SCREENSHOTS="$IOS_SCRATCH/screenshots"
readonly EXAMPLE_SCREENSHOTS="$REPO_ROOT/Examples/screenshots/ios"
readonly SAMPLE_LIST="$REPO_ROOT/Scripts/ios-programs/sample.txt"
readonly MACOS_ONLY_LIST="$REPO_ROOT/Scripts/ios-programs/macos-only.txt"
readonly EXTREME_LIST="$REPO_ROOT/Scripts/ios-programs/extreme.txt"
readonly PAPERPLANE="$REPO_ROOT/.build/release/paperplane"
failures=0

flat_name() {
    echo "${1#Conformance/}" | sed 's|/|__|g'
}

note_failure() {
    echo "FAIL $*" | tee -a "$RESULTS/summary.txt"
    failures=$((failures + 1))
}

location_fixture() {
    { grep -F "\"$1\":" "$REPO_ROOT/Conformance/capability-fixtures.json" || true; } | sed -E 's/.*": "(.*)",?$/\1/'
}

host_fixture() {
    { grep -F "\"$1\":" "$REPO_ROOT/Conformance/host-fixtures.json" || true; } | sed -E 's/^ *"[^"]*": (\{.*\}),?$/\1/'
}

macos_reference() {
    deadline 900 swift build --package-path "$REPO_ROOT" -c release --product paperplane >&2
    mkdir -p "$RESULTS/macos"
    local file name status
    while IFS= read -r file; do
        name=$(flat_name "$file")
        status=0
        (cd "$REPO_ROOT" && PAPER_PLANE_LOCATION=$(location_fixture "${file#Conformance/}") PAPER_PLANE_HOST_ACCESS=$(host_fixture "${file#Conformance/}") deadline 60 "$PAPERPLANE" run "$file" > "$RESULTS/macos/$name.out" 2> "$RESULTS/macos/$name.err") || status=$?
        echo "$status" > "$RESULTS/macos/$name.status"
    done < "$RESULTS/accepted.txt"
}

check_for_ios() {
    local file=$1 name=$2
    if ! (cd "$REPO_ROOT" && deadline 60 "$PAPERPLANE" check "$file" --platform ios > "$RESULTS/check/$name.txt" 2>&1); then
        note_failure "$file does not validate for iOS: $(head -3 "$RESULTS/check/$name.txt" | tr '\n' ' ')"
        return 1
    fi
}

check_rejected_for_ios() {
    local file=$1 name
    name=$(flat_name "$file")
    if (cd "$REPO_ROOT" && deadline 60 "$PAPERPLANE" check "$file" --platform ios > "$RESULTS/check/$name.txt" 2>&1); then
        note_failure "$file uses macOS-only APIs but validates for iOS"
    elif ! grep -q 'unavailableOnPlatform' "$RESULTS/check/$name.txt"; then
        note_failure "$file is rejected for iOS without unavailableOnPlatform: $(head -1 "$RESULTS/check/$name.txt")"
    else
        echo "rejected for iOS as expected: $(head -1 "$RESULTS/check/$name.txt")" >> "$RESULTS/summary.txt"
    fi
}

run_accepted_batch() {
    local data=$1
    rm -rf "$data/Documents/accepted" "$data/Documents/results/accepted"
    mkdir -p "$data/Documents/accepted"
    local file name fixture
    : > "$data/Documents/accepted/list.txt"
    while IFS= read -r file; do
        name=$(flat_name "$file")
        cp "$REPO_ROOT/$file" "$data/Documents/accepted/$name"
        fixture=$(location_fixture "${file#Conformance/}")
        [ -z "$fixture" ] || printf '%s' "$fixture" > "$data/Documents/accepted/$name.location"
        fixture=$(host_fixture "${file#Conformance/}")
        [ -z "$fixture" ] || printf '%s' "$fixture" > "$data/Documents/accepted/$name.host"
        echo "$name" >> "$data/Documents/accepted/list.txt"
    done < "$RESULTS/accepted.txt"
    launch_host batch accepted/list.txt results/accepted
    if ! wait_for_done "$data/Documents/results/accepted/log.txt" 1200; then
        note_failure "the Accepted batch did not finish within 20 minutes"
    fi
    terminate_host
    local matched=0 total=0 ios_status
    while IFS= read -r file; do
        name=$(flat_name "$file")
        total=$((total + 1))
        ios_status=$(head -1 "$data/Documents/results/accepted/$name.status" 2>/dev/null || echo missing)
        if [ "$(cat "$RESULTS/macos/$name.status")" != 0 ]; then
            note_failure "$file does not complete on macOS either"
        elif [ "$ios_status" != completed ]; then
            note_failure "$file on iOS: $(tr '\n' ' ' < "$data/Documents/results/accepted/$name.status" 2>/dev/null)"
        elif ! cmp -s "$RESULTS/macos/$name.out" "$data/Documents/results/accepted/$name.out"; then
            note_failure "$file prints differently on iOS"
            cp "$data/Documents/results/accepted/$name.out" "$RESULTS/$name.ios.out"
        else
            matched=$((matched + 1))
        fi
    done < "$RESULTS/accepted.txt"
    echo "Accepted: $matched of $total print exactly what the macOS engine prints" | tee -a "$RESULTS/summary.txt"
}

show_program() {
    local data=$1 file=$2 screenshot=$3
    local name
    name=$(flat_name "$file")
    rm -rf "$data/Documents/results/$name"
    mkdir -p "$data/Documents/programs" "$(dirname "$screenshot")"
    cp "$REPO_ROOT/$file" "$data/Documents/programs/$name"
    launch_host view "programs/$name" "results/$name"
    local log="$data/Documents/results/$name/log.txt"
    if ! wait_for_done "$log" 20; then
        note_failure "$file did not finish within 20 seconds on iOS"
    fi
    simctl io "$DEVICE" screenshot "$screenshot" >/dev/null 2>&1 || note_failure "$file: no screenshot"
    terminate_host
    mkdir -p "$RESULTS/views"
    cp "$log" "$RESULTS/views/$name.log" 2>/dev/null || true
    if ! grep -qx "first frame drawn" "$log" 2>/dev/null; then
        note_failure "$file drew no first frame on iOS: $(tr '\n' ' ' < "$log" 2>/dev/null)"
    elif grep -q '^failure' "$log"; then
        note_failure "$file reported a failure on iOS: $(grep '^failure' "$log")"
    else
        echo "ok $file" >> "$RESULTS/summary.txt"
    fi
}

run_extreme_programs() {
    local data=$1 file expectation name log started elapsed
    while IFS=$'\t' read -r file expectation; do
        name=$(flat_name "$file")
        rm -rf "$data/Documents/results/$name"
        mkdir -p "$data/Documents/programs"
        cp "$REPO_ROOT/$file" "$data/Documents/programs/$name"
        started=$(date +%s)
        launch_host view "programs/$name" "results/$name"
        log="$data/Documents/results/$name/log.txt"
        if ! wait_for_done "$log" 40; then
            note_failure "$file did not finish within 40 seconds on iOS"
        fi
        elapsed=$(( $(date +%s) - started ))
        simctl io "$DEVICE" screenshot "$SCREENSHOTS/extreme-$(basename "$file" .swift).png" >/dev/null 2>&1 || true
        terminate_host
        if [ "$expectation" = drawn ]; then
            if grep -qx "first frame drawn" "$log" 2>/dev/null && ! grep -q '^failure' "$log"; then
                echo "extreme ok $file in ${elapsed}s" >> "$RESULTS/summary.txt"
            else
                note_failure "$file: $(tr '\n' ' ' < "$log" 2>/dev/null)"
            fi
        elif grep -q "^failure.*$expectation" "$log" 2>/dev/null; then
            echo "extreme stopped as expected $file in ${elapsed}s: $(grep '^failure' "$log" | head -1)" >> "$RESULTS/summary.txt"
        else
            note_failure "$file should stop with '$expectation': $(tr '\n' ' ' < "$log" 2>/dev/null)"
        fi
    done < "$EXTREME_LIST"
}

run_benchmarks() {
    local data=$1
    rm -rf "$data/Documents/bench" "$data/Documents/results/bench"
    mkdir -p "$data/Documents/bench"
    cp "$REPO_ROOT/Benchmarks/compile-500-lines.swift" "$REPO_ROOT/Benchmarks/vm-loop-and-recursion.swift" "$data/Documents/bench/"
    printf 'compile-500-lines.swift\nvm-loop-and-recursion.swift\n' > "$data/Documents/bench/list.txt"
    launch_host bench bench/list.txt results/bench
    wait_for_done "$data/Documents/results/bench/log.txt" 600 || note_failure "the benchmarks did not finish within 10 minutes"
    terminate_host
    grep 'median' "$data/Documents/results/bench/log.txt" | sed 's/^/iOS simulator, /' | tee -a "$RESULTS/summary.txt" || true
}

prepare_results() {
    rm -rf "$RESULTS"
    mkdir -p "$RESULTS/check" "$SCREENSHOTS" "$EXAMPLE_SCREENSHOTS"
    (cd "$REPO_ROOT" && find Conformance/Accepted -name '*.swift' -not -path 'Conformance/Accepted/packages/*' | sort) > "$RESULTS/accepted.txt"
}

start_device() {
    build_host
    find_device
    boot_device
    install_host
}

check_sample_and_examples() {
    deadline 900 swift build --package-path "$REPO_ROOT" -c release --product paperplane >&2
    while IFS= read -r file; do check_for_ios "$file" "$(flat_name "$file")" || true; done < "$SAMPLE_LIST"
    while IFS= read -r file; do check_rejected_for_ios "$file"; done < "$MACOS_ONLY_LIST"
    for file in "$REPO_ROOT"/Examples/ios/*.swift; do
        check_for_ios "Examples/ios/$(basename "$file")" "example-$(basename "$file")" || true
    done
}

show_sample_and_examples() {
    local data=$1
    while IFS= read -r file; do
        show_program "$data" "$file" "$SCREENSHOTS/$(flat_name "$file" | sed 's/\.swift$/.png/')"
    done < "$SAMPLE_LIST"
    for file in "$REPO_ROOT"/Examples/ios/*.swift; do
        show_program "$data" "Examples/ios/$(basename "$file")" "$SCREENSHOTS/example-$(basename "$file" .swift).png"
    done
}

readonly HOST_RESOURCES="$REPO_ROOT/Scripts/host-resources"

add_host_resources() {
    mkdir -p "$APP/en.lproj"
    cp "$HOST_RESOURCES/Localizable.strings" "$APP/en.lproj/Localizable.strings"
    cp "$HOST_RESOURCES/Localizable.strings" "$APP/Localizable.strings"
    cp "$HOST_RESOURCES/logo.png" "$APP/logo.png"
    deadline 120 xcrun actool "$HOST_RESOURCES/Assets.xcassets" --compile "$APP" --platform iphonesimulator \
        --minimum-deployment-target "$(minimum_ios)" --output-partial-info-plist "$RESULTS/assets.plist" >/dev/null
    plutil -replace CFBundleDevelopmentRegion -string en "$APP/Info.plist"
    codesign --force --sign - "$APP" >/dev/null 2>&1
}

host_resource_frames() {
    local side=$1 file
    for file in "$HOST_RESOURCES"/*.swift; do
        engine_frames "${file#"$REPO_ROOT"/}" "[]" "$RESULTS/resources/$side/$(basename "$file" .swift)"
    done
}

compare_host_resources() {
    mkdir -p "$COMPARE_RESULTS"
    override_status_bar
    host_resource_frames bare
    add_host_resources
    install_host
    host_resource_frames hosted
    local file name bare hosted verdict
    for file in "$HOST_RESOURCES"/*.swift; do
        name=$(basename "$file" .swift)
        bare="$RESULTS/resources/bare/$name"
        hosted="$RESULTS/resources/hosted/$name"
        if [ ! -s "$bare/0.png" ] || [ ! -s "$hosted/0.png" ]; then
            note_failure "host resources, $name: no first frame; see $RESULTS/resources"
        elif ! verdict=$("$PAPERPLANE" compare-images "$bare/0.png" "$hosted/0.png" 0 2>&1); then
            note_failure "host resources, $name: the host's resources changed the drawing: $verdict"
        elif [ "$(sort "$bare/output.txt")" != "$(sort "$hosted/output.txt")" ]; then
            note_failure "host resources, $name: the host's resources changed the output; see $RESULTS/resources"
        else
            echo "same with and without host resources: $name" | tee -a "$RESULTS/summary.txt"
        fi
    done
}

finish_slice() {
    cat "$RESULTS/summary.txt" 2>/dev/null || true
    echo "$failures failures"
    [ "$failures" = 0 ]
}

trap 'terminate_host; shutdown_if_booted_by_us' EXIT
case "${1:-all}" in
    accepted)
        prepare_results
        macos_reference
        start_device
        run_accepted_batch "$(container)"
        finish_slice
        ;;
    sample)
        prepare_results
        check_sample_and_examples
        start_device
        show_sample_and_examples "$(container)"
        finish_slice
        ;;
    extreme)
        prepare_results
        start_device
        run_extreme_programs "$(container)"
        finish_slice
        ;;
    bench)
        prepare_results
        start_device
        run_benchmarks "$(container)"
        finish_slice
        ;;
    resources)
        prepare_results
        deadline 900 swift build --package-path "$REPO_ROOT" -c release --product paperplane >&2
        start_device
        compare_host_resources
        finish_slice
        ;;
    compare)
        deadline 900 swift build --package-path "$REPO_ROOT" -c release --product paperplane >&2
        start_device
        compare_with_swiftc
        check_links_stay_in_the_program
        [ "$compare_failures" = 0 ]
        ;;
    all)
        prepare_results
        macos_reference
        check_sample_and_examples
        start_device
        data=$(container)
        run_accepted_batch "$data"
        show_sample_and_examples "$data"
        run_extreme_programs "$data"
        run_benchmarks "$data"
        compare_with_swiftc
        check_links_stay_in_the_program
        compare_host_resources
        failures=$((failures + compare_failures))
        echo "$(grep -c '^ok ' "$RESULTS/summary.txt") programs drew a first frame on iOS with no failure"
        echo "$failures failures; details in $RESULTS/summary.txt"
        [ "$failures" = 0 ]
        ;;
    *)
        echo "usage: $0 [all|accepted|sample|extreme|bench|resources|compare]" >&2
        exit 2
        ;;
esac
