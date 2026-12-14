import Engine
import Foundation

public struct ConformancePackageInput {
    public let files: [SourceFile]
    public let resources: PackageResourceSet
}

public struct ConformancePackageResourceFailure: Error, CustomStringConvertible {
    public let issues: [PackageResourceIssue]

    public var description: String {
        "the fixture's resources have issues: " + issues.map(\.description).joined(separator: "; ")
    }
}

public enum ConformancePackages {
    public static let programFileName = "main.swift"

    public static func importedNames(by source: String) -> [String] {
        guard let pattern = try? Regex(#"(?m)^import (\w+)\s*$"#) else { return [] }
        let names = source.matches(of: pattern).compactMap { match in match.output[1].substring.map(String.init) }
        return Array(Set(names)).sorted()
    }

    public static func fixtureDirectories(in root: URL) -> [String: URL] {
        let entries = (try? FileManager.default.contentsOfDirectory(at: root, includingPropertiesForKeys: [.isDirectoryKey])) ?? []
        var found: [String: URL] = [:]
        for entry in entries where FileManager.default.fileExists(atPath: entry.appending(path: "Package.swift").path) {
            found[entry.lastPathComponent] = entry
        }
        return found
    }

    public static func moduleFiles(named name: String, in fixture: URL) throws -> [SourceFile] {
        let sources = fixture.appending(path: "Sources/\(name)")
        return try regularFiles(under: sources).filter { $0.pathExtension == "swift" }.map { url in
            let relative = url.path.dropFirst(sources.path.count + 1)
            return SourceFile(name: "\(name)/\(relative)", content: try String(contentsOf: url, encoding: .utf8), module: name)
        }
    }

    public static func input(for source: String, packages root: URL) throws -> ConformancePackageInput? {
        let fixtures = fixtureDirectories(in: root)
        let imported = importedNames(by: source).compactMap { name in fixtures[name].map { (name, $0) } }
        guard !imported.isEmpty else { return nil }
        let files = try imported.flatMap { try moduleFiles(named: $0.0, in: $0.1) } + [SourceFile(name: programFileName, content: source)]
        let resources = try imported.compactMap { try moduleResources(named: $0.0, in: $0.1) }
        return ConformancePackageInput(files: files, resources: PackageResourceSet(resources))
    }

    public static func moduleResources(named name: String, in fixture: URL) throws -> ModuleResources? {
        let sources = fixture.appending(path: "Sources/\(name)")
        let hasResources = regularFiles(under: sources).contains { $0.pathExtension != "swift" }
        guard hasResources else { return nil }
        let loaded = try loadModuleResources(module: name, from: sources)
        guard loaded.issues.isEmpty else { throw ConformancePackageResourceFailure(issues: loaded.issues) }
        return loaded.resources
    }

    public static func regularFiles(under directory: URL) -> [URL] {
        let enumerator = FileManager.default.enumerator(at: directory, includingPropertiesForKeys: [.isRegularFileKey])
        return (enumerator?.compactMap { $0 as? URL } ?? [])
            .filter { (try? $0.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile) == true }
            .sorted { $0.path < $1.path }
    }
}
