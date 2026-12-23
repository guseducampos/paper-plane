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

let usesVendoredFrameworks = ProcessInfo.processInfo.environment["PAPER_PLANE_SWIFTSYNTAX_FRAMEWORKS"] != nil

let syntaxDependencies: [Target.Dependency] = usesVendoredFrameworks
    ? syntaxModules.map { .byName(name: $0) }
    : syntaxModules.filter { !$0.hasPrefix("_") }.map { .product(name: $0, package: "swift-syntax") }

let vendoredTargets: [Target] = usesVendoredFrameworks
    ? syntaxModules.map { .binaryTarget(name: $0, path: "\(vendoredFrameworks)/\($0).xcframework") }
    : []

func documentation(_ target: String) -> [String] { ["\(target).md"] }

let minimumMacOSVersion = "26.0"
let minimumIOSVersion = "26.0"
let macOSSDKVersion = "27.2"

let executableLinking: [LinkerSetting] = [
    .unsafeFlags(
        ["-Xlinker", "-platform_version", "-Xlinker", "macos", "-Xlinker", minimumMacOSVersion, "-Xlinker", macOSSDKVersion],
        .when(platforms: [.macOS])
    ),
    .unsafeFlags(
        ["-Xlinker", "-order_file", "-Xlinker", "\(Context.packageDirectory)/Scripts/perf/hot-loop.order"],
        .when(platforms: [.macOS], configuration: .release)
    ),
]

let package = Package(
    name: "PaperPlane",
    platforms: [.macOS(minimumMacOSVersion), .iOS(minimumIOSVersion)],
    products: [
        .library(name: "Engine", targets: ["Engine"]),
        .library(name: "PaperPlane", targets: ["PaperPlane"]),
        .library(name: "PaperPlaneAgent", targets: ["PaperPlaneAgent"]),
        .executable(name: "paperplane", targets: ["PaperPlaneCLI"]),
        .executable(name: "PaperPlaneShowcase", targets: ["PaperPlaneShowcase"]),
    ],
    dependencies: usesVendoredFrameworks
        ? []
        : [.package(url: "https://github.com/swiftlang/swift-syntax.git", exact: Version(stringLiteral: swiftSyntaxVersion))],
    targets: vendoredTargets + [
        .target(name: "EngineDiagnostics", exclude: documentation("EngineDiagnostics")),
        .target(name: "EngineBytecode", exclude: documentation("EngineBytecode")),
        .target(name: "EngineIR", dependencies: ["EngineDiagnostics"], exclude: documentation("EngineIR")),
        .target(name: "EngineParse", dependencies: ["EngineDiagnostics"] + syntaxDependencies, exclude: documentation("EngineParse")),
        .target(name: "EngineResolve", dependencies: ["EngineDiagnostics", "EngineIR", "EngineParse", "EngineBytecode"] + syntaxDependencies, exclude: documentation("EngineResolve")),
        .target(name: "EngineCompile", dependencies: ["EngineDiagnostics", "EngineIR", "EngineBytecode"], exclude: documentation("EngineCompile")),
        .target(name: "EngineVM", dependencies: ["EngineBytecode"], exclude: documentation("EngineVM")),
        .target(
            name: "Engine",
            dependencies: ["EngineDiagnostics", "EngineParse", "EngineResolve", "EngineCompile", "EngineVM"],
            exclude: documentation("Engine")
        ),
        .target(name: "EngineSwiftUI", dependencies: ["EngineVM"], exclude: documentation("EngineSwiftUI")),
        .target(name: "PaperPlane", dependencies: ["Engine", "EngineSwiftUI"], exclude: documentation("PaperPlane")),
        .target(
            name: "PaperPlaneAgent",
            dependencies: ["Engine"],
            exclude: documentation("PaperPlaneAgent"),
            resources: [.embedInCode("Skill/render-cards/SKILL.md")]
        ),
        .target(name: "BindingGenerator", dependencies: syntaxDependencies, exclude: documentation("BindingGenerator")),
        .executableTarget(name: "bindgen", dependencies: ["BindingGenerator"], exclude: documentation("bindgen")),
        .target(name: "ViewSnapshot", exclude: documentation("ViewSnapshot")),
        .target(name: "EngineHarness", dependencies: ["PaperPlane", "Engine", "EngineSwiftUI", "ViewSnapshot"], exclude: documentation("EngineHarness")),
        .executableTarget(
            name: "PaperPlaneCLI",
            dependencies: ["PaperPlaneAgent", "Engine", "EngineSwiftUI", "EngineHarness", "ViewSnapshot"],
            exclude: documentation("PaperPlaneCLI"),
            linkerSettings: executableLinking
        ),
        .target(name: "IOSDriver", exclude: documentation("IOSDriver")),
        .target(name: "Capabilities", exclude: documentation("Capabilities")),
        .executableTarget(name: "PaperPlaneHost", dependencies: ["PaperPlane", "IOSDriver"], exclude: documentation("PaperPlaneHost")),
        .executableTarget(
            name: "PaperPlaneShowcase",
            dependencies: ["PaperPlane", "PaperPlaneAgent"],
            exclude: documentation("PaperPlaneShowcase"),
            linkerSettings: executableLinking
        ),
        .testTarget(name: "BindingGeneratorTests", dependencies: ["BindingGenerator"], exclude: documentation("BindingGeneratorTests")),
        .target(name: "TestBootstrap", path: "Tests/TestBootstrap", exclude: documentation("TestBootstrap")),
        .testTarget(name: "EngineTests", dependencies: ["PaperPlane", "PaperPlaneAgent", "PaperPlaneShowcase", "Engine", "EngineBytecode", "EngineVM", "EngineHarness", "EngineSwiftUI", "ViewSnapshot", "Capabilities", "TestBootstrap"], exclude: documentation("EngineTests")),
        .testTarget(name: "ConformanceTests", dependencies: ["PaperPlaneAgent", "Engine", "EngineSwiftUI", "EngineHarness", "ViewSnapshot", "BindingGenerator", "PaperPlaneCLI", "TestBootstrap"], exclude: documentation("ConformanceTests")),
    ],
    swiftLanguageModes: [.v6]
)
