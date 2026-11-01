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

let package = Package(
    name: "DynamicUI",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "Engine", targets: ["Engine"]),
        .executable(name: "dui", targets: ["dui"]),
    ],
    dependencies: usesVendoredFrameworks
        ? []
        : [.package(url: "https://github.com/swiftlang/swift-syntax.git", exact: Version(stringLiteral: swiftSyntaxVersion))],
    targets: vendoredTargets + [
        .target(name: "EngineDiagnostics"),
        .target(name: "EngineBytecode"),
        .target(name: "EngineIR", dependencies: ["EngineDiagnostics"]),
        .target(name: "EngineParse", dependencies: ["EngineDiagnostics"] + syntaxDependencies),
        .target(name: "EngineResolve", dependencies: ["EngineDiagnostics", "EngineIR", "EngineParse"] + syntaxDependencies),
        .target(name: "EngineCompile", dependencies: ["EngineDiagnostics", "EngineIR", "EngineBytecode"]),
        .target(name: "EngineVM", dependencies: ["EngineBytecode"]),
        .target(
            name: "Engine",
            dependencies: ["EngineDiagnostics", "EngineParse", "EngineResolve", "EngineCompile", "EngineVM"]
        ),
        .executableTarget(name: "dui", dependencies: ["Engine"]),
        .testTarget(name: "EngineTests", dependencies: ["Engine", "EngineBytecode", "EngineVM"]),
        .testTarget(name: "ConformanceTests", dependencies: ["Engine"]),
    ],
    swiftLanguageModes: [.v6]
)
