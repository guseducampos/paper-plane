swiftSyntaxVersion=$(sed -n 's/^let swiftSyntaxVersion = "\(.*\)"$/\1/p' "$1/Package.swift")
if [ -n "${PAPER_PLANE_SWIFTSYNTAX_FRAMEWORKS+set}" ]; then
    echo "SwiftSyntax: prebuilt frameworks, as PAPER_PLANE_SWIFTSYNTAX_FRAMEWORKS asks" >&2
elif [ -n "$swiftSyntaxVersion" ] && [ -d "$1/Vendor/SwiftSyntax/$swiftSyntaxVersion" ]; then
    export PAPER_PLANE_SWIFTSYNTAX_FRAMEWORKS=1
    echo "SwiftSyntax: prebuilt frameworks from Vendor/SwiftSyntax/$swiftSyntaxVersion" >&2
else
    echo "SwiftSyntax: built from source; Scripts/build-swiftsyntax-frameworks.sh makes later builds faster" >&2
fi
unset swiftSyntaxVersion
