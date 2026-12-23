#!/bin/zsh
set -euo pipefail

cd "$(dirname "$0")/.."
unset PAPER_PLANE_SWIFTSYNTAX_FRAMEWORKS

package=Integration/Standalone
scratch=$PWD/.build/standalone-check
modulesAConsumerNeverBuilds=(EngineHarness ViewSnapshot IOSDriver BindingGenerator Capabilities TestBootstrap PaperPlaneHost PaperPlaneShowcase PaperPlaneCLI PaperPlaneAgent bindgen)
uiFrameworks='/(SwiftUI|SwiftUICore|AppKit|UIKit|Charts)\.framework/'

fail() {
    echo "standalone check failed: $1" >&2
    exit 1
}

builtModule() {
    find "$scratch" -name "$1.swiftmodule" -print -quit
}

rm -rf "$scratch"
swift build --package-path "$package" --scratch-path "$scratch" || fail "the consumer package does not build from an empty build folder"
products=$(swift build --package-path "$package" --scratch-path "$scratch" --show-bin-path) || fail "SwiftPM could not name the folder of built products"

headless=$("$products/Headless") || fail "Headless stopped with an error"
[[ "$headless" == "42" ]] || fail "Headless printed '$headless', not 42"

viewHost=$("$products/ViewHost") || fail "ViewHost stopped with an error"
[[ "$viewHost" == "Counter reached 2" ]] || fail "ViewHost printed '$viewHost', not 'Counter reached 2'"

linked=$(otool -L "$products/Headless")
if grep -Eq "$uiFrameworks" <<< "$linked"; then
    fail "Headless, which uses only Engine, links a UI framework"
fi

[[ -n "$(builtModule Engine)" ]] || fail "no built Engine module under $scratch, so the module check below would prove nothing"
for module in $modulesAConsumerNeverBuilds; do
    [[ -z "$(builtModule "$module")" ]] || fail "the consumer build compiled $module"
done

echo "standalone check passed"
