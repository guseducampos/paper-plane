#!/bin/bash
set -u
cd "$(dirname "$0")/.."
source Scripts/swiftsyntax-mode.sh "$PWD"
dui=${DUI:-.build/debug/dui}
platform=${1:-macos}
[ -x "$dui" ] || swift build --product dui >/dev/null || exit 1
passed=0
total=0
for program in Examples/census/*.swift; do
    total=$((total + 1))
    output=$(timeout 60 "$dui" check "$program" --platform "$platform" 2>&1)
    status=$?
    if [ "$status" -eq 0 ]; then
        passed=$((passed + 1))
    else
        printf '%s\n' "$output" | grep -v ': warning: '
        [ "$status" -eq 1 ] || echo "$program: exit $status"
    fi
done
echo "census on $platform: $passed of $total pass"
