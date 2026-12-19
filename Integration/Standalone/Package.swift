// swift-tools-version: 6.4
import PackageDescription

let package = Package(
    name: "Standalone",
    platforms: [.macOS(.v26), .iOS(.v26)],
    dependencies: [.package(name: "PaperPlane", path: "../..")],
    targets: [
        .executableTarget(name: "Headless", dependencies: [.product(name: "Engine", package: "PaperPlane")]),
        .executableTarget(name: "ViewHost", dependencies: [.product(name: "PaperPlane", package: "PaperPlane")]),
    ]
)
