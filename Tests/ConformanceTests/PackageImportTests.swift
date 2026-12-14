import Engine
import EngineSwiftUI
import Foundation
import Testing

private func scratchFolder(_ label: String) throws -> URL {
    let folder = FileManager.default.temporaryDirectory.appending(path: "dui-add-\(label)-\(UUID().uuidString)", directoryHint: .isDirectory)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    return folder
}

private func swiftPackage(_ manifest: String, files: [String: String]) throws -> URL {
    let root = try scratchFolder("package").appending(path: "Kit", directoryHint: .isDirectory)
    try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    try Data(manifest.utf8).write(to: root.appending(path: "Package.swift"))
    for (path, content) in files {
        let url = root.appending(path: path)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data(content.utf8).write(to: url)
    }
    return root
}

private func add(_ package: URL, into output: URL) async throws -> ProcessOutput {
    try await ProcessRunner.run(executable: duiExecutable, arguments: ["add", "--spm", package.path, "--output", output.path], timeout: 300)
}

private let kitTarget = """
// swift-tools-version: 6.4
import PackageDescription

let package = Package(
    name: "Kit",
    platforms: [.macOS(.v26)],
    products: [.library(name: "Kit", targets: ["Kit"])],
    TARGETS
)
"""

private let kitSource = "import SwiftUI\n\npublic let kitName = \"kit\"\n"

@Suite("Package import", .serialized)
struct PackageImportTests {
    @MainActor
    @Test("A package dui add wrote from the DesignKit fixture draws the resources program like a swift build of the fixture")
    func importedFixtureMatchesSwiftc() async throws {
        let output = try scratchFolder("designkit")
        let added = try await add(PackageFixtures.root.appending(path: "DesignKit"), into: output)
        #expect(added.exit == .exited(0), "\(added.stderrText)")
        let package = try DesignSystemPackage(contentsOf: output.appending(path: "DesignKit.duipackage"))
        #expect(package.manifest.defaultLocalization == "en")
        let program = try #require(ConformanceLayout.renderedPrograms.first { $0.relativePath == "Rendered/Packages/design-kit-resources.swift" })
        let compiled = compileProgram(source: try program.source(), named: PackageFixtures.programFileName, packages: [package])
        try await checkRenderedProgram(program, shape: .processDefault, compiledByEngine: compiled)
    }

    @Test("dui add refuses a package that depends on another package, and writes nothing")
    func dependenciesAreRefused() async throws {
        let manifest = kitTarget
            .replacingOccurrences(of: "    products: [.library(name: \"Kit\", targets: [\"Kit\"])],", with: "    products: [.library(name: \"Kit\", targets: [\"Kit\"])],\n    dependencies: [.package(path: \"../Other\")],")
            .replacingOccurrences(of: "TARGETS", with: "targets: [.target(name: \"Kit\")]")
        let package = try swiftPackage(manifest, files: ["Sources/Kit/Kit.swift": kitSource])
        let output = try scratchFolder("dependency")
        let added = try await add(package, into: output)
        #expect(added.exit == .exited(1))
        #expect(added.stderrText.contains("depends on other packages"), "\(added.stderrText)")
        #expect(try FileManager.default.contentsOfDirectory(atPath: output.path).isEmpty)
    }

    @Test("dui add refuses a target with build settings")
    func buildSettingsAreRefused() async throws {
        let manifest = kitTarget.replacingOccurrences(of: "TARGETS", with: "targets: [.target(name: \"Kit\", swiftSettings: [.enableUpcomingFeature(\"ExistentialAny\")])]")
        let package = try swiftPackage(manifest, files: ["Sources/Kit/Kit.swift": kitSource])
        let added = try await add(package, into: try scratchFolder("settings"))
        #expect(added.exit == .exited(1))
        #expect(added.stderrText.contains("build settings"), "\(added.stderrText)")
    }

    @Test("dui add leaves copied resources out with a warning and keeps processed ones")
    func copiedResourcesAreLeftOut() async throws {
        let manifest = kitTarget.replacingOccurrences(of: "TARGETS", with: "targets: [.target(name: \"Kit\", resources: [.copy(\"Data\"), .process(\"Strings\")])]")
        let package = try swiftPackage(manifest, files: [
            "Sources/Kit/Kit.swift": kitSource,
            "Sources/Kit/Data/config.json": "{}",
            "Sources/Kit/Strings/en.lproj/Localizable.strings": "\"kit\" = \"Kit\";\n",
        ])
        let output = try scratchFolder("copied")
        let added = try await add(package, into: output)
        #expect(added.exit == .exited(0), "\(added.stderrText)")
        #expect(added.stderrText.contains("copied resource"), "\(added.stderrText)")
        let imported = try DesignSystemPackage(contentsOf: output.appending(path: "Kit.duipackage"))
        #expect(imported.resources.moduleNames == ["Kit"])
        #expect(!FileManager.default.fileExists(atPath: output.appending(path: "Kit.duipackage/Modules/Kit/Resources/Data/config.json").path))
    }

    @Test("dui add refuses a package the engine cannot compile, and writes nothing")
    func uncompilablePackagesAreRefused() async throws {
        let manifest = kitTarget.replacingOccurrences(of: "TARGETS", with: "targets: [.target(name: \"Kit\")]")
        let package = try swiftPackage(manifest, files: ["Sources/Kit/Kit.swift": "import SwiftUI\n\npublic actor Store {}\n"])
        let output = try scratchFolder("uncompilable")
        let added = try await add(package, into: output)
        #expect(added.exit == .exited(1))
        #expect(added.stderrText.contains("Kit/Kit/Kit.swift:3"), "\(added.stderrText)")
        #expect(try FileManager.default.contentsOfDirectory(atPath: output.path).isEmpty)
    }

    @Test("dui add will not replace a folder it did not write")
    func foreignFoldersAreKept() async throws {
        let manifest = kitTarget.replacingOccurrences(of: "TARGETS", with: "targets: [.target(name: \"Kit\")]")
        let package = try swiftPackage(manifest, files: ["Sources/Kit/Kit.swift": kitSource])
        let output = try scratchFolder("foreign")
        let foreign = output.appending(path: "Kit.duipackage/notes.txt")
        try FileManager.default.createDirectory(at: foreign.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data("mine".utf8).write(to: foreign)
        let added = try await add(package, into: output)
        #expect(added.exit == .exited(1))
        #expect(FileManager.default.fileExists(atPath: foreign.path))
    }
}
