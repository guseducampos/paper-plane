// swift-tools-version: 6.4
import PackageDescription

let package = Package(
    name: "LabelKit",
    platforms: [.macOS(.v26), .iOS(.v26)],
    products: [.library(name: "LabelKit", type: .static, targets: ["LabelKit"])],
    targets: [.target(name: "LabelKit")]
)
