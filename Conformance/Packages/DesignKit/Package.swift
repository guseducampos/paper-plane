// swift-tools-version: 6.4
import PackageDescription

let package = Package(
    name: "DesignKit",
    defaultLocalization: "en",
    platforms: [.macOS(.v26), .iOS(.v26)],
    products: [.library(name: "DesignKit", type: .static, targets: ["DesignKit"])],
    targets: [.target(name: "DesignKit", resources: [.process("Resources")])]
)
