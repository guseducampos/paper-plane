#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
source "$ROOT/Scripts/swiftsyntax-mode.sh" "$ROOT"
OUT="$ROOT/.build/perf"
PERF="$ROOT/Scripts/perf"
RUNS="${PERF_RUNS:-7}"
WARMUPS="${PERF_WARMUPS:-2}"
MAX_LOAD="${PERF_MAX_LOAD:-3}"
LOAD_WAIT_LIMIT="${PERF_LOAD_WAIT_SECONDS:-1800}"
REPEATS="${PERF_PROFILE_REPEATS:-200}"
ALL_PROGRAMS="empty ui-dashboard ui-rows ui-settings-form ui-editable-rows view-tree ui-animated-toggle ui-list-rows-1000 ui-lazy-toggle-rows-10000"
PROGRAMS="${PERF_ONLY:-$ALL_PROGRAMS}"
SIDES="${PERF_SIDES:-engine native appkit web-vanilla web-react}"
SDK_PATH="$(xcrun --sdk macosx --show-sdk-path)"
MIN_MACOS="$(sed -n 's/^let minimumMacOSVersion = "\(.*\)"$/\1/p' "$ROOT/Package.swift")"
SWIFTC_FLAGS=(-O -wmo -g -swift-version 6 -target "arm64-apple-macos$MIN_MACOS" -sdk "$SDK_PATH")

source_of() {
    case "$1" in
        empty) echo "$PERF/programs/empty.swift" ;;
        *) echo "$ROOT/Benchmarks/$1.swift" ;;
    esac
}

steps_of() {
    case "$1" in
        empty) echo '[]' ;;
        ui-dashboard) echo '[0, 1, 0, {"toggle": 0, "to": false}, {"type": 1, "text": "co"}]' ;;
        ui-rows) echo '[0, {"type": 0, "text": "hello"}, {"toggle": 1, "to": true}]' ;;
        ui-settings-form) echo '[{"type": 0, "text": "Ada"}, 0, {"toggle": 2, "to": true}, 1]' ;;
        ui-editable-rows) echo '[0, {"toggle": 0, "to": true}, 0, {"toggle": 2, "to": false}]' ;;
        view-tree) echo '[0, 0]' ;;
        ui-animated-toggle) echo '[0, 0, 0]' ;;
        ui-list-rows-1000) echo '[0, 1, 2, 0]' ;;
        ui-lazy-toggle-rows-10000) echo '[0, {"toggle": 0, "to": true}, 0]' ;;
        *) echo "unknown program $1" >&2; exit 2 ;;
    esac
}

page_of() {
    case "$2" in
        web-vanilla) echo "$ROOT/Benchmarks/web/$1/index.html" ;;
        web-react) echo "$ROOT/Benchmarks/web/$1/react.html" ;;
    esac
}

digest() {
    cat "$@" | shasum -a 256 | cut -c1-16
}

compiler_identity() {
    xcrun swiftc --version 2>&1 | head -1
    echo "${SWIFTC_FLAGS[*]}"
}

build_engine() {
    echo "building paperplane in release" >&2
    (cd "$ROOT" && swift build -c release --product paperplane >&2)
    PAPERPLANE="$ROOT/.build/release/paperplane"
}

native_binary() {
    local program="$1" source key directory
    source="$(source_of "$program")"
    key="$( { compiler_identity; cat "$source" "$ROOT/Sources/ViewSnapshot/ViewSnapshot.swift" "$ROOT/Sources/PaperPlaneCLI/PerfProbe.swift" "$PERF/NativePerfDriver.swift"; } | shasum -a 256 | cut -c1-16)"
    directory="$OUT/native/$program-$key"
    if [ ! -x "$directory/program" ]; then
        echo "building $program with swiftc -O" >&2
        rm -rf "$directory.staging"
        mkdir -p "$directory.staging"
        {
            cat "$source"
            printf '\ntypealias Button<Label: View> = RecordingButton<Label>\n'
            printf 'typealias Toggle<Label: View> = RecordingToggle<Label>\n'
            printf 'typealias TextField<Label: View> = RecordingTextField<Label>\n'
            printf 'exit(await runNativePerf { ContentView() })\n'
        } > "$directory.staging/main.swift"
        (cd "$directory.staging" && xcrun swiftc "${SWIFTC_FLAGS[@]}" -module-name program main.swift \
            "$ROOT/Sources/ViewSnapshot/ViewSnapshot.swift" "$ROOT/Sources/PaperPlaneCLI/PerfProbe.swift" "$PERF/NativePerfDriver.swift" \
            -o program >&2)
        rm -rf "$directory"
        mv "$directory.staging" "$directory"
    fi
    echo "$directory/program"
}

appkit_source() {
    echo "$ROOT/Benchmarks/appkit/$1.swift"
}

has_appkit() {
    [ -f "$(appkit_source "$1")" ]
}

appkit_binary() {
    local program="$1" source key directory
    source="$(appkit_source "$program")"
    key="$( { compiler_identity; cat "$source" "$ROOT/Sources/PaperPlaneCLI/PerfProbe.swift" "$PERF/AppKitPerfDriver.swift"; } | shasum -a 256 | cut -c1-16)"
    directory="$OUT/appkit/$program-$key"
    if [ ! -x "$directory/program" ]; then
        echo "building the AppKit $program with swiftc -O" >&2
        rm -rf "$directory.staging"
        mkdir -p "$directory.staging"
        {
            cat "$source"
            printf '\nexit(runAppKitPerf { makeContentView() })\n'
        } > "$directory.staging/main.swift"
        (cd "$directory.staging" && xcrun swiftc "${SWIFTC_FLAGS[@]}" -module-name program main.swift \
            "$ROOT/Sources/PaperPlaneCLI/PerfProbe.swift" "$PERF/AppKitPerfDriver.swift" -o program >&2)
        rm -rf "$directory"
        mv "$directory.staging" "$directory"
    fi
    echo "$directory/program"
}

web_host() {
    local key directory
    key="$( { compiler_identity; cat "$PERF/webhost/main.swift" "$ROOT/Sources/PaperPlaneCLI/PerfProbe.swift"; } | shasum -a 256 | cut -c1-16)"
    directory="$OUT/bin/webhost-$key"
    if [ ! -x "$directory/webhost" ]; then
        echo "building webhost with swiftc -O" >&2
        mkdir -p "$directory"
        xcrun swiftc "${SWIFTC_FLAGS[@]}" -module-name webhost "$PERF/webhost/main.swift" "$ROOT/Sources/PaperPlaneCLI/PerfProbe.swift" \
            -o "$directory/webhost" >&2
    fi
    echo "$directory/webhost"
}

load_average() {
    sysctl -n vm.loadavg | awk '{print $2}'
}

stray_processes() {
    pgrep -fl 'swiftpm-testing-helper|\.build/(release|debug)/paperplane |xcodebuild|swift-build|Simulator\.app' 2>/dev/null | grep -v "^$$ " || true
    xcrun simctl list devices booted 2>/dev/null | grep -E '\(Booted\)' || true
}

wait_for_quiet() {
    local waited=0 strays
    while true; do
        strays="$(stray_processes)"
        if [ -z "$strays" ] && awk -v load="$(load_average)" -v limit="$MAX_LOAD" 'BEGIN { exit !(load < limit) }'; then
            return 0
        fi
        if [ "$waited" -ge "$LOAD_WAIT_LIMIT" ]; then
            echo "load average $(load_average) or stray processes did not settle after ${LOAD_WAIT_LIMIT}s:" >&2
            echo "$strays" >&2
            exit 3
        fi
        if [ $((waited % 60)) -eq 0 ]; then
            echo "waiting: load average $(load_average)${strays:+, stray processes: $strays}" >&2
        fi
        sleep 10
        waited=$((waited + 10))
    done
}

wait_for_helpers_to_exit() {
    local file="$1" pids pid tries
    pids="$(awk '/^process_/ && $2 != "Host" {print $4}' "$file" | sort -u)"
    for pid in $pids; do
        tries=0
        while kill -0 "$pid" 2>/dev/null && [ "$tries" -lt 100 ]; do
            sleep 0.1
            tries=$((tries + 1))
        done
    done
}

run_side() {
    local program="$1" side="$2" output="$3" steps
    steps="$(steps_of "$program")"
    case "$side" in
        engine) "$PAPERPLANE" perf "$(source_of "$program")" "$steps" ;;
        native) "$(native_binary "$program")" "$steps" ;;
        appkit) "$(appkit_binary "$program")" "$steps" ;;
        web-vanilla|web-react) "$WEBHOST" "$(page_of "$program" "$side")" "$steps" "$(window_size "$program")" ;;
    esac > "$output" 2> "$output.stderr"
}

window_size() {
    cat "$OUT/sizes/$1"
}

probe_window_size() {
    local program="$1"
    mkdir -p "$OUT/sizes"
    "$(native_binary "$program")" '[]' | awk '/^window / {printf "%dx%d\n", $2, $3}' > "$OUT/sizes/$program"
}

rotated_sides() {
    local offset="$1" sides=($SIDES) count index
    count="${#sides[@]}"
    for ((index = 0; index < count; index++)); do
        printf '%s ' "${sides[$(((index + offset) % count))]}"
    done
}

measure() {
    local stamp raw program run side output load
    stamp="$(date +%Y%m%d-%H%M%S)"
    raw="$OUT/raw/$stamp"
    mkdir -p "$raw"
    {
        echo "commit $(git -C "$ROOT" rev-parse --short HEAD)$(git -C "$ROOT" diff --quiet HEAD -- Sources || echo '+changes')"
        echo "machine $(sysctl -n machdep.cpu.brand_string) $(($(sysctl -n hw.memsize) / 1073741824)) GB"
        echo "os $(sw_vers -productVersion) $(sw_vers -buildVersion)"
        echo "sdk $(xcrun --sdk macosx --show-sdk-version)"
        echo "swiftc $(xcrun swiftc --version 2>&1 | head -1)"
        echo "runs $RUNS warmups $WARMUPS"
    } > "$raw/meta.txt"
    for program in $PROGRAMS; do
        probe_window_size "$program"
        for ((run = 0; run < WARMUPS + RUNS; run++)); do
            for side in $(rotated_sides "$run"); do
                if [ "$side" = appkit ] && ! has_appkit "$program"; then
                    continue
                fi
                wait_for_quiet
                load="$(load_average)"
                mkdir -p "$raw/$program/$side"
                output="$raw/$program/$side/$run.txt"
                echo "$program $side run $run (load $load)" >&2
                if ! run_side "$program" "$side" "$output"; then
                    echo "failed: $program $side run $run" >&2
                    cat "$output.stderr" >&2
                fi
                echo "load $load" >> "$output"
                echo "warmup $([ "$run" -lt "$WARMUPS" ] && echo 1 || echo 0)" >> "$output"
                case "$side" in web-*) wait_for_helpers_to_exit "$output" ;; esac
                sleep 1
            done
        done
    done
    rm -f "$OUT/raw/latest"
    ln -s "$stamp" "$OUT/raw/latest"
    /usr/bin/python3 -I "$PERF/aggregate.py" "$raw" "$OUT"
}

wait_for_repeats() {
    local log="$1" pid="$2" tries=0
    until grep -q '^repeat_start' "$log" 2>/dev/null; do
        sleep 0.1
        tries=$((tries + 1))
        if [ "$tries" -gt 600 ] || ! kill -0 "$pid" 2>/dev/null; then
            echo "the program did not reach its repeated steps" >&2
            cat "$log" >&2
            return 1
        fi
    done
}

profile_one() {
    local name="$1" trace="$OUT/profiles/$1.trace" log="$OUT/profiles/$1.log" seconds="${PERF_PROFILE_SECONDS:-20}" pid
    shift
    rm -rf "$trace" "$OUT/profiles/$name.xml" "$OUT/profiles/$name.sample.txt"
    env -i HOME="$HOME" PATH=/usr/bin:/bin "$@" > "$log" 2>&1 &
    pid=$!
    wait_for_repeats "$log" "$pid"
    xcrun xctrace record --template 'Time Profiler' --attach "$pid" --time-limit "${seconds}s" --output "$trace" --no-prompt > "$log.xctrace" 2>&1 || true
    kill "$pid" 2>/dev/null || true
    wait "$pid" 2>/dev/null || true
    if [ -d "$trace" ]; then
        xcrun xctrace export --input "$trace" --xpath '/trace-toc/run[@number="1"]/data/table[@schema="time-profile"]' > "$OUT/profiles/$name.xml"
        return 0
    fi
    echo "xctrace recorded nothing for $name, using sample instead" >&2
    env -i HOME="$HOME" PATH=/usr/bin:/bin "$@" > "$log" 2>&1 &
    pid=$!
    wait_for_repeats "$log" "$pid"
    sample "$pid" "$seconds" -mayDie -file "$OUT/profiles/$name.sample.txt" > /dev/null 2>&1 || true
    kill "$pid" 2>/dev/null || true
    wait "$pid" 2>/dev/null || true
}

profile() {
    mkdir -p "$OUT/profiles"
    local program
    for program in ui-dashboard ui-rows; do
        wait_for_quiet
        profile_one "engine-$program" "$PAPERPLANE" perf "$(source_of "$program")" "$(steps_of "$program")" --repeat "$REPEATS"
    done
    native_binary ui-dashboard > /dev/null
    wait_for_quiet
    profile_one "native-ui-dashboard" "$(native_binary ui-dashboard)" "$(steps_of ui-dashboard)" "$REPEATS"
    /usr/bin/python3 -I "$PERF/profile_summary.py" "$OUT/profiles"
}

mode="${1:-measure}"
mkdir -p "$OUT"
build_engine
for program in $PROGRAMS; do
    native_binary "$program" > /dev/null
    if has_appkit "$program"; then
        appkit_binary "$program" > /dev/null
    fi
done
WEBHOST="$(web_host)"
case "$mode" in
    measure) measure ;;
    profile) profile ;;
    all) measure; profile ;;
    report) /usr/bin/python3 -I "$PERF/aggregate.py" "$OUT/raw/latest" "$OUT" ;;
    *) echo "usage: Scripts/perf-baseline.sh [measure|profile|all|report]" >&2; exit 2 ;;
esac
