#!/bin/bash
set -euo pipefail

readonly SWIFT_SYNTAX_COMMIT=050f1a346fbbac0ca2cfb15a95274f7bd1cf0ccf
readonly SWIFT_SYNTAX_URL=https://github.com/swiftlang/swift-syntax.git
readonly SWIFT_MODULES=(SwiftSyntax SwiftParser SwiftParserDiagnostics SwiftDiagnostics SwiftBasicFormat)
readonly MARKER_MODULES=(SwiftSyntax509 SwiftSyntax510 SwiftSyntax600 SwiftSyntax601 SwiftSyntax602 SwiftSyntax603 SwiftSyntax604)
readonly C_MODULE=_SwiftSyntaxCShims
readonly PLATFORMS=(macos ios-simulator ios)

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
MINIMUM_IOS=$(sed -n 's/^let minimumIOSVersion = "\(.*\)"$/\1/p' "$REPO_ROOT/Package.swift")
readonly MINIMUM_IOS
if [ -z "$MINIMUM_IOS" ]; then
    echo "Package.swift does not declare minimumIOSVersion" >&2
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
    platforms: [.macOS("MINIMUM_MACOS"), .iOS("MINIMUM_IOS")],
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
    sed -i '' -e "s/MINIMUM_MACOS/$MINIMUM_MACOS/" -e "s/MINIMUM_IOS/$MINIMUM_IOS/" "$WORK/bundle/Package.swift"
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

module_file_stem() {
    case $1 in
        macos) echo arm64-apple-macos ;;
        ios-simulator) echo arm64-apple-ios-simulator ;;
        ios) echo arm64-apple-ios ;;
    esac
}

platform_build_flags() {
    case $1 in
        macos) ;;
        ios-simulator)
            echo --triple "arm64-apple-ios$MINIMUM_IOS-simulator" --sdk "$(xcrun --sdk iphonesimulator --show-sdk-path)"
            ;;
        ios)
            echo --triple "arm64-apple-ios$MINIMUM_IOS" --sdk "$(xcrun --sdk iphoneos --show-sdk-path)"
            ;;
    esac
}

uses_versioned_layout() {
    [ "$1" = macos ]
}

framework_content_directory() {
    local platform=$1
    local framework=$2
    if uses_versioned_layout "$platform"; then
        echo "$framework/Versions/A"
    else
        echo "$framework"
    fi
}

finish_framework_layout() {
    local platform=$1
    local framework=$2
    local module=$3
    shift 3
    if ! uses_versioned_layout "$platform"; then
        mv "$framework/Resources/Info.plist" "$framework/Info.plist"
        rmdir "$framework/Resources"
        return
    fi
    ln -s A "$framework/Versions/Current"
    ln -s "Versions/Current/$module" "$framework/$module"
    local directory
    for directory in "$@"; do
        ln -s "Versions/Current/$directory" "$framework/$directory"
    done
}

create_xcframework() {
    local module=$1
    local arguments=()
    local platform
    for platform in "${PLATFORMS[@]}"; do
        arguments+=(-framework "$WORK/frameworks/$platform/$module.framework")
    done
    xcodebuild -create-xcframework -allow-internal-distribution \
        "${arguments[@]}" \
        -output "$WORK/xcframeworks/$module.xcframework" > /dev/null
}

package_swift_module() {
    local platform=$1
    local module=$2
    local framework="$WORK/frameworks/$platform/$module.framework"
    local content
    content=$(framework_content_directory "$platform" "$framework")
    local module_directory="$content/Modules/$module.swiftmodule"
    local stem
    stem=$(module_file_stem "$platform")
    mkdir -p "$module_directory" "$content/Resources"

    local objects=()
    while IFS= read -r object; do objects+=("$object"); done < <(object_files "$module")
    if [ "$module" = SwiftSyntax ]; then
        local marker
        for marker in "${MARKER_MODULES[@]}"; do
            while IFS= read -r object; do objects+=("$object"); done < <(object_files "$marker")
        done
    fi

    libtool -static -no_warning_for_no_symbols -o "$content/$module" "${objects[@]}"
    cp "$BIN/Modules/$module.swiftmodule" "$module_directory/$stem.swiftmodule"
    cp "$BIN/Modules/$module.swiftdoc" "$module_directory/$stem.swiftdoc"
    write_info_plist "$module" "$content/Resources/Info.plist"
    finish_framework_layout "$platform" "$framework" "$module" Modules Resources
}

package_c_module() {
    local platform=$1
    local headers="$WORK/swift-syntax/Sources/$C_MODULE/include"
    local framework="$WORK/frameworks/$platform/$C_MODULE.framework"
    local content
    content=$(framework_content_directory "$platform" "$framework")
    mkdir -p "$content/Headers" "$content/Modules" "$content/Resources"

    local objects=()
    while IFS= read -r object; do objects+=("$object"); done < <(object_files "$C_MODULE")
    libtool -static -no_warning_for_no_symbols -o "$content/$C_MODULE" "${objects[@]}"
    cp "$headers"/*.h "$content/Headers/"
    {
        echo "framework module $C_MODULE {"
        local header
        for header in "$headers"/*.h; do
            echo "    header \"$(basename "$header")\""
        done
        echo "    export *"
        echo "}"
    } > "$content/Modules/module.modulemap"
    write_info_plist "$C_MODULE" "$content/Resources/Info.plist"
    finish_framework_layout "$platform" "$framework" "$C_MODULE" Headers Modules Resources
}

build_platform() {
    local platform=$1
    local flags=(--package-path "$WORK/bundle" --scratch-path "$WORK/build-$platform" -c release --build-system native -Xswiftc -gnone)
    local extra
    read -r -a extra <<< "$(platform_build_flags "$platform")"
    flags+=(${extra[@]+"${extra[@]}"})
    swift build "${flags[@]}" > "$WORK/build-$platform.log" 2>&1 || {
        tail -20 "$WORK/build-$platform.log" >&2
        exit 1
    }
    BIN=$(swift build "${flags[@]}" --show-bin-path)
    mkdir -p "$WORK/frameworks/$platform"
    local module
    for module in "${SWIFT_MODULES[@]}"; do
        package_swift_module "$platform" "$module"
    done
    package_c_module "$platform"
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

for platform in "${PLATFORMS[@]}"; do
    build_platform "$platform"
done
for module in "${SWIFT_MODULES[@]}" "$C_MODULE"; do
    create_xcframework "$module"
done
install_output

echo "SwiftSyntax $SWIFT_SYNTAX_TAG frameworks written to $OUTPUT"
echo "Compiler: $(cat "$OUTPUT/COMPILER")"
