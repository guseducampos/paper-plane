#!/bin/bash
set -euo pipefail

readonly SWIFT_SYNTAX_COMMIT=050f1a346fbbac0ca2cfb15a95274f7bd1cf0ccf
readonly SWIFT_SYNTAX_URL=https://github.com/swiftlang/swift-syntax.git
readonly SWIFT_MODULES=(SwiftSyntax SwiftParser SwiftParserDiagnostics SwiftDiagnostics SwiftBasicFormat)
readonly MARKER_MODULES=(SwiftSyntax509 SwiftSyntax510 SwiftSyntax600 SwiftSyntax601 SwiftSyntax602 SwiftSyntax603 SwiftSyntax604)
readonly C_MODULE=_SwiftSyntaxCShims
readonly MODULE_FILE_STEM=arm64-apple-macos

REPO_ROOT=$(cd "$(dirname "$0")/.." && pwd)
readonly REPO_ROOT
SWIFT_SYNTAX_TAG=$(sed -n 's/^let swiftSyntaxVersion = "\(.*\)"$/\1/p' "$REPO_ROOT/Package.swift")
readonly SWIFT_SYNTAX_TAG
if [ -z "$SWIFT_SYNTAX_TAG" ]; then
    echo "Package.swift does not declare swiftSyntaxVersion" >&2
    exit 1
fi
MINIMUM_MACOS=$(sed -n 's/^let minimumMacOSVersion = "\(.*\)"$/\1/p' "$REPO_ROOT/Package.swift")
readonly MINIMUM_MACOS
if [ -z "$MINIMUM_MACOS" ]; then
    echo "Package.swift does not declare minimumMacOSVersion" >&2
    exit 1
fi
readonly OUTPUT="$REPO_ROOT/Vendor/SwiftSyntax/$SWIFT_SYNTAX_TAG"
WORK=$(mktemp -d)
readonly WORK
trap 'rm -rf "$WORK"' EXIT

clone_pinned_source() {
    git -c advice.detachedHead=false clone --quiet --depth 1 --branch "$SWIFT_SYNTAX_TAG" "$SWIFT_SYNTAX_URL" "$WORK/swift-syntax"
    local commit
    commit=$(git -C "$WORK/swift-syntax" rev-parse HEAD)
    if [ "$commit" != "$SWIFT_SYNTAX_COMMIT" ]; then
        echo "Tag $SWIFT_SYNTAX_TAG resolved to $commit, expected $SWIFT_SYNTAX_COMMIT" >&2
        exit 1
    fi
}

write_bundle_package() {
    mkdir -p "$WORK/bundle/Sources/Bundle"
    echo 'public let bundledSwiftSyntaxVersion = "'"$SWIFT_SYNTAX_TAG"'"' > "$WORK/bundle/Sources/Bundle/Bundle.swift"
    cat > "$WORK/bundle/Package.swift" <<'SWIFT'
// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "Bundle",
    platforms: [.macOS("MINIMUM_MACOS")],
    dependencies: [.package(path: "../swift-syntax")],
    targets: [
        .target(
            name: "Bundle",
            dependencies: [
                .product(name: "SwiftSyntax", package: "swift-syntax"),
                .product(name: "SwiftParser", package: "swift-syntax"),
                .product(name: "SwiftParserDiagnostics", package: "swift-syntax"),
                .product(name: "SwiftDiagnostics", package: "swift-syntax"),
                .product(name: "SwiftBasicFormat", package: "swift-syntax"),
            ]
        ),
    ]
)
SWIFT
    sed -i '' "s/MINIMUM_MACOS/$MINIMUM_MACOS/" "$WORK/bundle/Package.swift"
}

object_files() {
    local module=$1
    find "$BIN/$module.build" -type f -name '*.o'
}

write_info_plist() {
    local module=$1
    local destination=$2
    cat > "$destination" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key><string>$module</string>
    <key>CFBundleIdentifier</key><string>org.swift.$module</string>
    <key>CFBundleName</key><string>$module</string>
    <key>CFBundlePackageType</key><string>FMWK</string>
    <key>CFBundleShortVersionString</key><string>$SWIFT_SYNTAX_TAG</string>
    <key>CFBundleVersion</key><string>1</string>
</dict>
</plist>
PLIST
}

link_framework_layout() {
    local framework=$1
    local module=$2
    shift 2
    ln -s A "$framework/Versions/Current"
    ln -s "Versions/Current/$module" "$framework/$module"
    local directory
    for directory in "$@"; do
        ln -s "Versions/Current/$directory" "$framework/$directory"
    done
}

create_xcframework() {
    local framework=$1
    local module=$2
    xcodebuild -create-xcframework -allow-internal-distribution \
        -framework "$framework" \
        -output "$WORK/xcframeworks/$module.xcframework" > /dev/null
}

package_swift_module() {
    local module=$1
    local framework="$WORK/frameworks/$module.framework"
    local version="$framework/Versions/A"
    local module_directory="$version/Modules/$module.swiftmodule"
    mkdir -p "$module_directory" "$version/Resources"

    local objects=()
    while IFS= read -r object; do objects+=("$object"); done < <(object_files "$module")
    if [ "$module" = SwiftSyntax ]; then
        local marker
        for marker in "${MARKER_MODULES[@]}"; do
            while IFS= read -r object; do objects+=("$object"); done < <(object_files "$marker")
        done
    fi

    libtool -static -no_warning_for_no_symbols -o "$version/$module" "${objects[@]}"
    cp "$BIN/Modules/$module.swiftmodule" "$module_directory/$MODULE_FILE_STEM.swiftmodule"
    cp "$BIN/Modules/$module.swiftdoc" "$module_directory/$MODULE_FILE_STEM.swiftdoc"
    write_info_plist "$module" "$version/Resources/Info.plist"
    link_framework_layout "$framework" "$module" Modules Resources
    create_xcframework "$framework" "$module"
}

package_c_module() {
    local headers="$WORK/swift-syntax/Sources/$C_MODULE/include"
    local framework="$WORK/frameworks/$C_MODULE.framework"
    local version="$framework/Versions/A"
    mkdir -p "$version/Headers" "$version/Modules" "$version/Resources"

    local objects=()
    while IFS= read -r object; do objects+=("$object"); done < <(object_files "$C_MODULE")
    libtool -static -no_warning_for_no_symbols -o "$version/$C_MODULE" "${objects[@]}"
    cp "$headers"/*.h "$version/Headers/"
    {
        echo "framework module $C_MODULE {"
        local header
        for header in "$headers"/*.h; do
            echo "    header \"$(basename "$header")\""
        done
        echo "    export *"
        echo "}"
    } > "$version/Modules/module.modulemap"
    write_info_plist "$C_MODULE" "$version/Resources/Info.plist"
    link_framework_layout "$framework" "$C_MODULE" Headers Modules Resources
    create_xcframework "$framework" "$C_MODULE"
}

install_output() {
    swift --version 2>/dev/null | head -1 > "$WORK/xcframeworks/COMPILER"
    mkdir -p "$(dirname "$OUTPUT")"
    rm -rf "$OUTPUT"
    mv "$WORK/xcframeworks" "$OUTPUT"
}

clone_pinned_source
write_bundle_package
mkdir -p "$WORK/frameworks" "$WORK/xcframeworks"

build_flags=(--package-path "$WORK/bundle" -c release --build-system native -Xswiftc -gnone)
swift build "${build_flags[@]}" > "$WORK/build.log" 2>&1 || {
    tail -20 "$WORK/build.log" >&2
    exit 1
}
BIN=$(swift build "${build_flags[@]}" --show-bin-path)
readonly BIN

for module in "${SWIFT_MODULES[@]}"; do
    package_swift_module "$module"
done
package_c_module
install_output

echo "SwiftSyntax $SWIFT_SYNTAX_TAG frameworks written to $OUTPUT"
echo "Compiler: $(cat "$OUTPUT/COMPILER")"
