import Engine
import Foundation
import Testing

private func packageFolder(manifest: String, files: [String: String] = [:]) throws -> URL {
    let root = FileManager.default.temporaryDirectory.appending(path: "paperplane-test-\(UUID().uuidString)/Kit.paperplane", directoryHint: .isDirectory)
    try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    try Data(manifest.utf8).write(to: root.appending(path: "package.json"))
    for (path, content) in files {
        let url = root.appending(path: path)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data(content.utf8).write(to: url)
    }
    return root
}

private let kitManifest = "{ \"format\" : 1, \"name\" : \"Kit\", \"defaultLocalization\" : \"en\", \"modules\" : [ \"Kit\" ] }"
private let kitSource = "import SwiftUI\n\npublic let kitName = \"kit\"\n\npublic struct KitLabel: View {\n    public init() {}\n\n    public var body: some View {\n        Text(\"kit.label\", bundle: .module)\n    }\n}\n"

private func failure(_ body: () throws -> DesignSystemPackage) -> DesignSystemPackageError? {
    do {
        _ = try body()
        return nil
    } catch let error as DesignSystemPackageError {
        return error
    } catch {
        return nil
    }
}

@Suite
struct DesignSystemPackageTests {
    @Test func aPackageLoadsItsModulesAndResourcesAndCompilesWithAProgram() throws {
        let root = try packageFolder(manifest: kitManifest, files: [
            "Modules/Kit/Sources/Kit.swift": kitSource,
            "Modules/Kit/Resources/en.lproj/Localizable.strings": "\"kit.label\" = \"Kit label\";\n",
        ])
        let package = try DesignSystemPackage(contentsOf: root)
        #expect(package.manifest.modules == ["Kit"])
        #expect(package.files.map(\.module) == ["Kit"])
        #expect(package.resources.moduleNames == ["Kit"])
        let program = "import SwiftUI\nimport Kit\n\nprint(kitName)\n\nstruct ContentView: View {\n    var body: some View {\n        KitLabel()\n    }\n}\n"
        guard case .compiled(let compiled) = compileProgram(source: program, packages: [package]) else {
            Issue.record("the program did not compile against the package")
            return
        }
        #expect(compiled.packageResources.moduleNames == ["Kit"])
    }

    @Test func aPackageOfAnotherFormatIsRefused() throws {
        let root = try packageFolder(manifest: kitManifest.replacingOccurrences(of: "\"format\" : 1", with: "\"format\" : 2"), files: ["Modules/Kit/Sources/Kit.swift": kitSource])
        #expect(failure { try DesignSystemPackage(contentsOf: root) }?.reason.contains("format 2") == true)
    }

    @Test(arguments: [
        "{ \"format\" : 1, \"name\" : \"Kit\", \"modules\" : [ \"../Kit\" ] }",
        "{ \"format\" : 1, \"name\" : \"Kit\", \"modules\" : [ \"Kit\", \"Kit\" ] }",
        "{ \"format\" : 1, \"name\" : \"Kit\", \"modules\" : [ ] }",
        "{ \"format\" : 1, \"name\" : \"Kit\", \"defaultLocalization\" : \"../en\", \"modules\" : [ \"Kit\" ] }",
        "{ \"format\" : 1, \"modules\" : [ \"Kit\" ] }",
    ])
    func malformedManifestsAreRefused(manifest: String) throws {
        let root = try packageFolder(manifest: manifest, files: ["Modules/Kit/Sources/Kit.swift": kitSource])
        #expect(failure { try DesignSystemPackage(contentsOf: root) } != nil)
    }

    @Test func symbolicLinksInsideAPackageAreRefused() throws {
        let root = try packageFolder(manifest: kitManifest, files: ["Modules/Kit/Sources/Kit.swift": kitSource, "Modules/Kit/Resources/en.lproj/Localizable.strings": "\"a\" = \"b\";\n"])
        try FileManager.default.createSymbolicLink(at: root.appending(path: "Modules/Kit/Sources/Linked.swift"), withDestinationURL: URL(fileURLWithPath: "/etc/hosts"))
        #expect(failure { try DesignSystemPackage(contentsOf: root) }?.reason.contains("symbolic link") == true)
        try FileManager.default.removeItem(at: root.appending(path: "Modules/Kit/Sources/Linked.swift"))
        try FileManager.default.createSymbolicLink(at: root.appending(path: "Modules/Kit/Resources/en.lproj/Other.strings"), withDestinationURL: URL(fileURLWithPath: "/etc/hosts"))
        #expect(failure { try DesignSystemPackage(contentsOf: root) }?.reason.contains("symbolic link") == true)
    }

    @Test func resourceIssuesRefuseThePackageAndNameTheirFiles() throws {
        let root = try packageFolder(manifest: kitManifest, files: ["Modules/Kit/Sources/Kit.swift": kitSource, "Modules/Kit/Resources/Loose.png": "x"])
        let error = try #require(failure { try DesignSystemPackage(contentsOf: root) })
        #expect(error.issues.map(\.file) == ["Modules/Kit/Resources/Loose.png"])
    }

    @Test func aPackageOverItsSourceLimitIsRefused() throws {
        let large = String(repeating: "public let padding = 0\n", count: 1)
        var files = ["Modules/Kit/Sources/Kit.swift": kitSource]
        for index in 0...DesignSystemPackage.maximumFiles {
            files["Modules/Kit/Sources/File\(index).swift"] = large.replacingOccurrences(of: "padding", with: "padding\(index)")
        }
        let root = try packageFolder(manifest: kitManifest, files: files)
        #expect(failure { try DesignSystemPackage(contentsOf: root) }?.reason.contains("more than") == true)
    }

    @Test func twoPackagesCannotDeclareOneModule() throws {
        let first = try DesignSystemPackage(contentsOf: try packageFolder(manifest: kitManifest, files: ["Modules/Kit/Sources/Kit.swift": "public let one = 1\n"]))
        let second = try DesignSystemPackage(contentsOf: try packageFolder(manifest: kitManifest, files: ["Modules/Kit/Sources/Kit.swift": "public let two = 2\n"]))
        guard case .rejected(let diagnostics) = compileProgram(source: "import Kit\nprint(one)\n", packages: [first, second]) else {
            Issue.record("two packages with module Kit compiled together")
            return
        }
        #expect(diagnostics.first?.code == .ambiguous)
        let resources = ModuleResources(module: "Kit", bundleDirectory: FileManager.default.temporaryDirectory, colors: [:], images: [:])
        let files = [SourceFile(name: "Kit.swift", content: "public let one = 1\n", module: "Kit"), SourceFile(name: "main.swift", content: "import Kit\nprint(one)\n")]
        guard case .rejected = compileProgram(files: files, resources: PackageResourceSet([resources, resources])) else {
            Issue.record("one module's resources given twice compiled")
            return
        }
    }

    @Test func aPackageOverItsByteLimitIsRefusedBeforeReading() throws {
        let large = String(repeating: "// padding to pass the byte limit\n", count: DesignSystemPackage.maximumSourceBytes / 30)
        let root = try packageFolder(manifest: kitManifest, files: ["Modules/Kit/Sources/Kit.swift": kitSource, "Modules/Kit/Sources/Large.swift": large])
        #expect(failure { try DesignSystemPackage(contentsOf: root) }?.reason.contains("bytes of source") == true)
    }
}
