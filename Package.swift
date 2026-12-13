// swift-tools-version: 6.4
import Foundation
import PackageDescription

let swiftSyntaxVersion = "604.0.0"
let vendoredFrameworks = "Vendor/SwiftSyntax/\(swiftSyntaxVersion)"
let syntaxModules = [
    "SwiftSyntax",
    "SwiftParser",
    "SwiftParserDiagnostics",
    "SwiftDiagnostics",
    "SwiftBasicFormat",
    "_SwiftSyntaxCShims",
]

let usesVendoredFrameworks = ProcessInfo.processInfo.environment["DYNAMIC_UI_SWIFTSYNTAX_FROM_SOURCE"] == nil

let syntaxDependencies: [Target.Dependency] = usesVendoredFrameworks
    ? syntaxModules.map { .byName(name: $0) }
    : syntaxModules.filter { !$0.hasPrefix("_") }.map { .product(name: $0, package: "swift-syntax") }

let vendoredTargets: [Target] = usesVendoredFrameworks
    ? syntaxModules.map { .binaryTarget(name: $0, path: "\(vendoredFrameworks)/\($0).xcframework") }
    : []

let documentation = ["README.md"]

let minimumMacOSVersion = "26.0"
let minimumIOSVersion = "26.0"
let macOSSDKVersion = "27.2"

let recordsSDKVersion: [LinkerSetting] = [
    .unsafeFlags(
        ["-Xlinker", "-platform_version", "-Xlinker", "macos", "-Xlinker", minimumMacOSVersion, "-Xlinker", macOSSDKVersion],
        .when(platforms: [.macOS])
    ),
]

let package = Package(
    name: "DynamicUI",
    platforms: [.macOS(minimumMacOSVersion), .iOS(minimumIOSVersion)],
    products: [
        .library(name: "Engine", targets: ["Engine"]),
        .library(name: "DynamicUI", targets: ["DynamicUI"]),
        .executable(name: "dui", targets: ["dui"]),
        .executable(name: "DUIShowcase", targets: ["DUIShowcase"]),
    ],
    dependencies: usesVendoredFrameworks
        ? []
        : [.package(url: "https://github.com/swiftlang/swift-syntax.git", exact: Version(stringLiteral: swiftSyntaxVersion))],
    targets: vendoredTargets + [
        .target(name: "EngineDiagnostics", exclude: documentation),
        .target(name: "EngineBytecode", exclude: documentation),
        .target(name: "EngineIR", dependencies: ["EngineDiagnostics"], exclude: documentation),
        .target(name: "EngineParse", dependencies: ["EngineDiagnostics"] + syntaxDependencies, exclude: documentation),
        .target(name: "EngineResolve", dependencies: ["EngineDiagnostics", "EngineIR", "EngineParse", "EngineBytecode"] + syntaxDependencies, exclude: documentation),
        .target(name: "EngineCompile", dependencies: ["EngineDiagnostics", "EngineIR", "EngineBytecode"], exclude: documentation),
        .target(name: "EngineVM", dependencies: ["EngineBytecode"], exclude: documentation),
        .target(
            name: "Engine",
            dependencies: ["EngineDiagnostics", "EngineParse", "EngineResolve", "EngineCompile", "EngineVM"],
            exclude: documentation
        ),
        .target(name: "EngineSwiftUI", dependencies: ["EngineVM"], exclude: documentation),
        .target(name: "DynamicUI", dependencies: ["Engine", "EngineSwiftUI"], exclude: documentation),
        .target(name: "BindingGenerator", dependencies: syntaxDependencies, exclude: documentation),
        .executableTarget(name: "bindgen", dependencies: ["BindingGenerator"], exclude: documentation),
        .target(name: "ViewSnapshot", exclude: documentation),
        .target(name: "EngineHarness", dependencies: ["DynamicUI", "Engine", "EngineSwiftUI", "ViewSnapshot"], exclude: documentation),
        .executableTarget(
            name: "dui",
            dependencies: ["Engine", "EngineSwiftUI", "EngineHarness", "ViewSnapshot"],
            exclude: documentation,
            linkerSettings: recordsSDKVersion
        ),
        .target(name: "IOSDriver", exclude: documentation),
        .target(name: "Capabilities", exclude: documentation),
        .executableTarget(name: "DUIHost", dependencies: ["DynamicUI", "IOSDriver"], exclude: documentation),
        .executableTarget(
            name: "DUIShowcase",
            dependencies: ["DynamicUI"],
            exclude: documentation,
            linkerSettings: recordsSDKVersion
        ),
        .testTarget(name: "BindingGeneratorTests", dependencies: ["BindingGenerator"], exclude: documentation),
        .target(name: "TestBootstrap", path: "Tests/TestBootstrap", exclude: documentation),
        .testTarget(name: "EngineTests", dependencies: ["DynamicUI", "Engine", "EngineBytecode", "EngineVM", "EngineHarness", "EngineSwiftUI", "ViewSnapshot", "Capabilities", "TestBootstrap"], exclude: documentation),
        .testTarget(name: "ConformanceTests", dependencies: ["Engine", "EngineSwiftUI", "EngineHarness", "ViewSnapshot", "BindingGenerator", "dui", "TestBootstrap"], exclude: documentation),
    ],
    swiftLanguageModes: [.v6]
)
