import Engine
import EngineSwiftUI
import Foundation
import Testing

private func scratchFolder(_ label: String) throws -> URL {
    let folder = FileManager.default.temporaryDirectory.appending(path: "paperplane-add-\(label)-\(UUID().uuidString)", directoryHint: .isDirectory)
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
    try await ProcessRunner.run(executable: paperplaneExecutable, arguments: ["add", "--spm", package.path, "--output", output.path], timeout: 300)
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
    @Test("A package paperplane add wrote from the DesignKit fixture draws the resources program like a swift build of the fixture")
    func importedFixtureMatchesSwiftc() async throws {
        let output = try scratchFolder("designkit")
        let added = try await add(PackageFixtures.root.appending(path: "DesignKit"), into: output)
        #expect(added.exit == .exited(0), "\(added.stderrText)")
        let package = try DesignSystemPackage(contentsOf: output.appending(path: "DesignKit.paperplane"))
        #expect(package.manifest.defaultLocalization == "en")
        guard let program = ConformanceLayout.renderedPrograms.first(where: { $0.relativePath == "Rendered/Packages/design-kit-resources.swift" }) else {
            #expect(ProcessInfo.processInfo.environment["PAPER_PLANE_ONLY"] != nil, "Rendered/Packages/design-kit-resources.swift is missing")
            return
        }
        let compiled = compileProgram(source: try program.source(), named: PackageFixtures.programFileName, packages: [package])
        try await checkRenderedProgram(program, shape: .processDefault, compiledByEngine: compiled)
    }

    @Test("paperplane add refuses a package that depends on another package, and writes nothing")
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

    @Test("paperplane add refuses a target with build settings")
    func buildSettingsAreRefused() async throws {
        let manifest = kitTarget.replacingOccurrences(of: "TARGETS", with: "targets: [.target(name: \"Kit\", swiftSettings: [.enableUpcomingFeature(\"ExistentialAny\")])]")
        let package = try swiftPackage(manifest, files: ["Sources/Kit/Kit.swift": kitSource])
        let added = try await add(package, into: try scratchFolder("settings"))
        #expect(added.exit == .exited(1))
        #expect(added.stderrText.contains("build settings"), "\(added.stderrText)")
    }

    @Test("paperplane add leaves copied resources out with a warning and keeps processed ones")
    func copiedResourcesAreLeftOut() async throws {
        let manifest = kitTarget
            .replacingOccurrences(of: "    name: \"Kit\",", with: "    name: \"Kit\",\n    defaultLocalization: \"en\",")
            .replacingOccurrences(of: "TARGETS", with: "targets: [.target(name: \"Kit\", resources: [.copy(\"Data\"), .process(\"Strings\")])]")
        let package = try swiftPackage(manifest, files: [
            "Sources/Kit/Kit.swift": kitSource,
            "Sources/Kit/Data/config.json": "{}",
            "Sources/Kit/Strings/en.lproj/Localizable.strings": "\"kit\" = \"Kit\";\n",
        ])
        let output = try scratchFolder("copied")
        let added = try await add(package, into: output)
        #expect(added.exit == .exited(0), "\(added.stderrText)")
        #expect(added.stderrText.contains("copied resource"), "\(added.stderrText)")
        let imported = try DesignSystemPackage(contentsOf: output.appending(path: "Kit.paperplane"))
        #expect(imported.resources.moduleNames == ["Kit"])
        #expect(!FileManager.default.fileExists(atPath: output.appending(path: "Kit.paperplane/Modules/Kit/Resources/Data/config.json").path))
    }

    @Test("paperplane add refuses a package the engine cannot compile, and writes nothing")
    func uncompilablePackagesAreRefused() async throws {
        let manifest = kitTarget.replacingOccurrences(of: "TARGETS", with: "targets: [.target(name: \"Kit\")]")
        let package = try swiftPackage(manifest, files: ["Sources/Kit/Kit.swift": "import SwiftUI\n\npublic actor Store {}\n"])
        let scratch = try scratchFolder("uncompilable")
        let output = scratch.appending(path: "first/second", directoryHint: .isDirectory)
        let added = try await add(package, into: output)
        #expect(added.exit == .exited(1))
        #expect(added.stderrText.contains("Kit/Kit/Kit.swift:3"), "\(added.stderrText)")
        #expect(try FileManager.default.contentsOfDirectory(atPath: scratch.path).isEmpty, "the folders paperplane add created stayed")
    }

    @Test("paperplane add will not replace a folder it did not write")
    func foreignFoldersAreKept() async throws {
        let manifest = kitTarget.replacingOccurrences(of: "TARGETS", with: "targets: [.target(name: \"Kit\")]")
        let package = try swiftPackage(manifest, files: ["Sources/Kit/Kit.swift": kitSource])
        let output = try scratchFolder("foreign")
        let foreign = output.appending(path: "Kit.paperplane/notes.txt")
        try FileManager.default.createDirectory(at: foreign.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data("mine".utf8).write(to: foreign)
        let added = try await add(package, into: output)
        #expect(added.exit == .exited(1))
        #expect(FileManager.default.fileExists(atPath: foreign.path))
    }

    @Test("paperplane add refuses localized resources without a default localization, as SwiftPM does")
    func localizedResourcesNeedADefaultLocalization() async throws {
        let manifest = kitTarget.replacingOccurrences(of: "TARGETS", with: "targets: [.target(name: \"Kit\", resources: [.process(\"Strings\")])]")
        let package = try swiftPackage(manifest, files: ["Sources/Kit/Kit.swift": kitSource, "Sources/Kit/Strings/en.lproj/Localizable.strings": "\"kit\" = \"Kit\";\n"])
        let added = try await add(package, into: try scratchFolder("localized"))
        #expect(added.exit == .exited(1))
        #expect(added.stderrText.contains("defaultLocalization"), "\(added.stderrText)")
    }

    @Test("paperplane add copies only the files a target's sources list names")
    func aSourcesListLimitsTheModule() async throws {
        let manifest = kitTarget.replacingOccurrences(of: "TARGETS", with: "targets: [.target(name: \"Kit\", sources: [\"Kit.swift\"])]")
        let package = try swiftPackage(manifest, files: ["Sources/Kit/Kit.swift": kitSource, "Sources/Kit/Draft.swift": "public let draftName = \"draft\"\n"])
        let output = try scratchFolder("sources")
        let added = try await add(package, into: output)
        #expect(added.exit == .exited(0), "\(added.stderrText)")
        let imported = try DesignSystemPackage(contentsOf: output.appending(path: "Kit.paperplane"))
        #expect(imported.files.map(\.name) == ["Kit/Kit/Kit.swift"])
    }

    @Test("paperplane add refuses a target folder that is a symbolic link out of the package")
    func aLinkedTargetFolderIsRefused() async throws {
        let manifest = kitTarget.replacingOccurrences(of: "TARGETS", with: "targets: [.target(name: \"Kit\")]")
        let package = try swiftPackage(manifest, files: [:])
        let outside = package.deletingLastPathComponent().appending(path: "Outside", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: outside, withIntermediateDirectories: true)
        try Data(kitSource.utf8).write(to: outside.appending(path: "Kit.swift"))
        try FileManager.default.createDirectory(at: package.appending(path: "Sources"), withIntermediateDirectories: true)
        try FileManager.default.createSymbolicLink(at: package.appending(path: "Sources/Kit"), withDestinationURL: outside)
        let output = try scratchFolder("linked")
        let added = try await add(package, into: output)
        #expect(added.exit == .exited(1))
        #expect(added.stderrText.contains("leaves the package"), "\(added.stderrText)")
        #expect(try FileManager.default.contentsOfDirectory(atPath: output.path).isEmpty)
    }

    @Test("paperplane add refuses a package in the Swift 5 language mode")
    func swiftFiveModeIsRefused() async throws {
        let manifest = kitTarget
            .replacingOccurrences(of: "swift-tools-version: 6.4", with: "swift-tools-version: 5.9")
            .replacingOccurrences(of: "platforms: [.macOS(.v26)]", with: "platforms: [.macOS(.v14)]")
            .replacingOccurrences(of: "TARGETS", with: "targets: [.target(name: \"Kit\")]")
        let package = try swiftPackage(manifest, files: ["Sources/Kit/Kit.swift": kitSource])
        let added = try await add(package, into: try scratchFolder("swift5"))
        #expect(added.exit == .exited(1))
        #expect(added.stderrText.contains("Swift 6 language mode"), "\(added.stderrText)")
    }

    @Test("paperplane add replaces a package it wrote earlier, and paperplane run uses it through --package")
    func anEarlierPackageIsReplacedAndRuns() async throws {
        let manifest = kitTarget.replacingOccurrences(of: "TARGETS", with: "targets: [.target(name: \"Kit\")]")
        let package = try swiftPackage(manifest, files: ["Sources/Kit/Kit.swift": kitSource])
        let output = try scratchFolder("replaced")
        #expect(try await add(package, into: output).exit == .exited(0))
        try Data("import SwiftUI\n\npublic let kitName = \"kit two\"\n".utf8).write(to: package.appending(path: "Sources/Kit/Kit.swift"))
        #expect(try await add(package, into: output).exit == .exited(0))
        let program = output.appending(path: "main.swift")
        try Data("import Kit\nprint(kitName)\n".utf8).write(to: program)
        let run = try await ProcessRunner.run(executable: paperplaneExecutable, arguments: ["run", program.path, "--package", output.appending(path: "Kit.paperplane").path], timeout: 60)
        #expect(String(decoding: run.stdout, as: UTF8.self) == "kit two\n", "\(run.stderrText)")
        #expect(try FileManager.default.contentsOfDirectory(atPath: output.path).sorted() == ["Kit.paperplane", "main.swift"])
    }

    @Test("paperplane add refuses a package that declares no macOS platform, and creates no output folder")
    func aMissingPlatformIsRefused() async throws {
        let manifest = kitTarget
            .replacingOccurrences(of: "    platforms: [.macOS(.v26)],\n", with: "")
            .replacingOccurrences(of: "TARGETS", with: "targets: [.target(name: \"Kit\")]")
        let package = try swiftPackage(manifest, files: ["Sources/Kit/Kit.swift": kitSource])
        let output = try scratchFolder("platform").appending(path: "missing", directoryHint: .isDirectory)
        let added = try await add(package, into: output)
        #expect(added.exit == .exited(1))
        #expect(added.stderrText.contains("macOS platform"), "\(added.stderrText)")
        #expect(!FileManager.default.fileExists(atPath: output.path))
    }

    @Test("paperplane add reads an explicit Swift language mode", arguments: [(".v6", true), (".v5", false)])
    func explicitLanguageModes(mode: String, accepted: Bool) async throws {
        let manifest = kitTarget.replacingOccurrences(of: "TARGETS", with: "targets: [.target(name: \"Kit\")],\n    swiftLanguageModes: [\(mode)]")
        let package = try swiftPackage(manifest, files: ["Sources/Kit/Kit.swift": kitSource])
        let added = try await add(package, into: try scratchFolder("mode"))
        #expect(added.exit == .exited(accepted ? 0 : 1), "\(added.stderrText)")
        #expect(accepted || added.stderrText.contains("Swift 6 language mode"), "\(added.stderrText)")
    }

    @Test("paperplane add refuses localized resources copied with .copy")
    func copiedLocalizationsAreRefused() async throws {
        let manifest = kitTarget
            .replacingOccurrences(of: "    name: \"Kit\",", with: "    name: \"Kit\",\n    defaultLocalization: \"en\",")
            .replacingOccurrences(of: "TARGETS", with: "targets: [.target(name: \"Kit\", resources: [.copy(\"en.lproj\")])]")
        let package = try swiftPackage(manifest, files: ["Sources/Kit/Kit.swift": kitSource, "Sources/Kit/en.lproj/Localizable.strings": "\"k\" = \"v\";\n"])
        let added = try await add(package, into: try scratchFolder("copiedlproj"))
        #expect(added.exit == .exited(1))
        #expect(added.stderrText.contains(".copy"), "\(added.stderrText)")
    }

    @Test("paperplane add looks for a target in the package's first predefined source folder, as SwiftPM does")
    func theFirstSourceFolderOfThePackageIsUsed() async throws {
        let manifest = kitTarget.replacingOccurrences(of: "TARGETS", with: "targets: [.target(name: \"Kit\"), .target(name: \"Other\")]")
        let package = try swiftPackage(manifest, files: ["Sources/Other/Other.swift": "public let other = 1\n", "src/Kit/Kit.swift": kitSource])
        let added = try await add(package, into: try scratchFolder("srcfolder"))
        #expect(added.exit == .exited(1), "\(added.stderrText)")
        #expect(added.stderrText.contains("Sources/Kit does not exist"), "\(added.stderrText)")
        let srcOnly = kitTarget.replacingOccurrences(of: "TARGETS", with: "targets: [.target(name: \"Kit\")]")
        let srcPackage = try swiftPackage(srcOnly, files: ["src/Kit/Kit.swift": kitSource])
        let srcAdded = try await add(srcPackage, into: try scratchFolder("srconly"))
        #expect(srcAdded.exit == .exited(0), "\(srcAdded.stderrText)")
    }

    @Test("paperplane run refuses two packages that declare one module")
    func paperplaneRunRefusesRepeatedModules() async throws {
        let manifest = kitTarget.replacingOccurrences(of: "TARGETS", with: "targets: [.target(name: \"Kit\")]")
        let first = try swiftPackage(manifest, files: ["Sources/Kit/Kit.swift": "public let one = 1\n"])
        let second = try swiftPackage(manifest, files: ["Sources/Kit/Kit.swift": "public let two = 2\n"])
        let firstOutput = try scratchFolder("first")
        let secondOutput = try scratchFolder("second")
        #expect(try await add(first, into: firstOutput).exit == .exited(0))
        #expect(try await add(second, into: secondOutput).exit == .exited(0))
        let program = firstOutput.appending(path: "main.swift")
        try Data("import Kit\nprint(one, two)\n".utf8).write(to: program)
        let packages = [firstOutput, secondOutput].flatMap { ["--package", $0.appending(path: "Kit.paperplane").path] }
        let run = try await ProcessRunner.run(executable: paperplaneExecutable, arguments: ["run", program.path] + packages, timeout: 60)
        #expect(run.exit != .exited(0))
        #expect(run.stdout.isEmpty)
        #expect(run.stderrText.contains("given twice"), "\(run.stderrText)")
        let module = secondOutput.appending(path: "Kit", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: module, withIntermediateDirectories: true)
        try Data("public let two = 2\n".utf8).write(to: module.appending(path: "Kit.swift"))
        let mixed = try await ProcessRunner.run(executable: paperplaneExecutable, arguments: ["run", program.path, "--package", firstOutput.appending(path: "Kit.paperplane").path, "--module", module.path], timeout: 60)
        #expect(mixed.exit != .exited(0))
        #expect(mixed.stderrText.contains("given twice"), "\(mixed.stderrText)")
    }
}
