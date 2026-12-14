import Engine
import Foundation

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

    public static func files(for source: String, packages root: URL) throws -> [SourceFile]? {
        let fixtures = fixtureDirectories(in: root)
        let imported = importedNames(by: source).compactMap { name in fixtures[name].map { (name, $0) } }
        guard !imported.isEmpty else { return nil }
        return try imported.flatMap { try moduleFiles(named: $0.0, in: $0.1) } + [SourceFile(name: programFileName, content: source)]
    }

    public static func regularFiles(under directory: URL) -> [URL] {
        let enumerator = FileManager.default.enumerator(at: directory, includingPropertiesForKeys: [.isRegularFileKey])
        return (enumerator?.compactMap { $0 as? URL } ?? [])
            .filter { (try? $0.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile) == true }
            .sorted { $0.path < $1.path }
    }
}
