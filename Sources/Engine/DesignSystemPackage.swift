import EngineBytecode
import EngineDiagnostics
import Foundation

public struct DesignSystemPackageError: Error, Sendable, CustomStringConvertible {
    public let reason: String
    public let issues: [PackageResourceIssue]

    public var description: String {
        ([reason] + issues.map(\.description)).joined(separator: "\n")
    }
}

public struct DesignSystemPackageManifest: Codable, Sendable, Equatable {
    public static let currentFormat = 1

    public let format: Int
    public let name: String
    public let defaultLocalization: String?
    public let modules: [String]

    public init(name: String, defaultLocalization: String?, modules: [String]) {
        self.format = Self.currentFormat
        self.name = name
        self.defaultLocalization = defaultLocalization
        self.modules = modules
    }
}

public struct DesignSystemPackage: Sendable {
    public static let fileExtension = "paperplane"
    public static let manifestName = "package.json"
    public static let maximumFiles = 448
    public static let maximumSourceBytes = 768 << 10

    public let manifest: DesignSystemPackageManifest
    public let files: [SourceFile]
    public let resources: PackageResourceSet

    public var name: String { manifest.name }

    public static func sourcesDirectory(of module: String, in root: URL) -> URL {
        root.appending(path: "Modules/\(module)/Sources", directoryHint: .isDirectory)
    }

    public static func resourcesDirectory(of module: String, in root: URL) -> URL {
        root.appending(path: "Modules/\(module)/Resources", directoryHint: .isDirectory)
    }

    public init(contentsOf url: URL, cacheRoot: URL? = nil) throws {
        let root = url.standardizedFileURL.resolvingSymlinksInPath()
        let manifestData: Data
        do {
            manifestData = try Data(contentsOf: root.appending(path: Self.manifestName))
        } catch {
            throw DesignSystemPackageError(reason: "\(url.path) has no readable \(Self.manifestName)", issues: [])
        }
        guard let manifest = try? JSONDecoder().decode(DesignSystemPackageManifest.self, from: manifestData) else {
            throw DesignSystemPackageError(reason: "\(Self.manifestName) in \(url.path) is not a package manifest", issues: [])
        }
        guard manifest.format == DesignSystemPackageManifest.currentFormat else {
            throw DesignSystemPackageError(reason: "\(url.path) has package format \(manifest.format), and this engine reads format \(DesignSystemPackageManifest.currentFormat)", issues: [])
        }
        guard !manifest.modules.isEmpty, Set(manifest.modules).count == manifest.modules.count, manifest.modules.allSatisfy(isSwiftIdentifier) else {
            throw DesignSystemPackageError(reason: "\(url.path) must list each module once, by a Swift identifier", issues: [])
        }
        if let region = manifest.defaultLocalization, !isLanguageIdentifier(region) {
            throw DesignSystemPackageError(reason: "\(url.path) has the default localization \(region.debugDescription), which is not a language identifier", issues: [])
        }
        var files: [SourceFile] = []
        var resources: [ModuleResources] = []
        var issues: [PackageResourceIssue] = []
        var totalBytes = 0
        for module in manifest.modules {
            let sources = Self.sourcesDirectory(of: module, in: root)
            for file in try Self.swiftFiles(in: sources, under: root) {
                totalBytes += (try file.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
                guard totalBytes <= Self.maximumSourceBytes else {
                    throw DesignSystemPackageError(reason: "\(url.path) holds more than \(Self.maximumSourceBytes) bytes of source", issues: [])
                }
                let content = try String(contentsOf: file, encoding: .utf8)
                guard files.count < Self.maximumFiles else {
                    throw DesignSystemPackageError(reason: "\(url.path) holds more than \(Self.maximumFiles) source files", issues: [])
                }
                let relative = relativePath(of: file, in: sources)
                files.append(SourceFile(name: "\(manifest.name)/\(module)/\(relative)", content: content, module: module))
            }
            let resourceFolder = Self.resourcesDirectory(of: module, in: root)
            guard FileManager.default.fileExists(atPath: resourceFolder.path) else { continue }
            try Self.requireInside(resourceFolder, root: root)
            try Self.rejectSymbolicLinks(in: resourceFolder)
            guard moduleHasResources(resourceFolder) else { continue }
            let loaded = try loadModuleResources(module: module, from: resourceFolder, developmentRegion: manifest.defaultLocalization, cacheRoot: cacheRoot)
            issues += loaded.issues.map { PackageResourceIssue(file: "Modules/\(module)/Resources/\($0.file)", reason: $0.reason) }
            resources.append(loaded.resources)
        }
        guard issues.isEmpty else {
            throw DesignSystemPackageError(reason: "\(url.path) has resources the engine does not read exactly", issues: issues)
        }
        self.manifest = manifest
        self.files = files
        self.resources = PackageResourceSet(resources)
    }

    private static func swiftFiles(in sources: URL, under root: URL) throws -> [URL] {
        try requireInside(sources, root: root)
        let keys: [URLResourceKey] = [.isRegularFileKey, .isSymbolicLinkKey]
        guard let enumerator = FileManager.default.enumerator(at: sources, includingPropertiesForKeys: keys, options: [.skipsHiddenFiles]) else { return [] }
        var found: [URL] = []
        for case let url as URL in enumerator {
            let values = try url.resourceValues(forKeys: Set(keys))
            if values.isSymbolicLink == true {
                throw DesignSystemPackageError(reason: "\(url.path) is a symbolic link, which a package may not hold", issues: [])
            }
            if values.isRegularFile == true, url.pathExtension == "swift" {
                found.append(url)
            }
        }
        return found.sorted { $0.path < $1.path }
    }

    private static func rejectSymbolicLinks(in folder: URL) throws {
        guard let enumerator = FileManager.default.enumerator(at: folder, includingPropertiesForKeys: [.isSymbolicLinkKey]) else { return }
        for case let url as URL in enumerator where (try? url.resourceValues(forKeys: [.isSymbolicLinkKey]).isSymbolicLink) == true {
            throw DesignSystemPackageError(reason: "\(url.path) is a symbolic link, which a package may not hold", issues: [])
        }
    }

    private static func requireInside(_ folder: URL, root: URL) throws {
        let resolved = folder.standardizedFileURL.resolvingSymlinksInPath().pathComponents
        let rootComponents = root.standardizedFileURL.resolvingSymlinksInPath().pathComponents
        guard resolved.starts(with: rootComponents) else {
            throw DesignSystemPackageError(reason: "\(folder.path) leaves the package folder", issues: [])
        }
    }
}

public func compileProgram(files: [SourceFile], packages: [DesignSystemPackage], system: SystemVersion? = nil, platform: TargetPlatform = .current) -> CompileResult {
    if let repeated = repeatedModule(in: packages, files: files) {
        return .rejected([Diagnostic(code: .ambiguous, position: .unknown, item: "module \(repeated), declared by two packages or by a package and the program", alternative: "give each package's modules their own names")])
    }
    return compileProgram(files: packages.flatMap(\.files) + files, resources: PackageResourceSet(packages.flatMap(\.resources.modules)), system: system, platform: platform)
}

private func repeatedModule(in packages: [DesignSystemPackage], files: [SourceFile]) -> String? {
    var seen = Set(files.compactMap(\.module))
    for module in packages.flatMap(\.manifest.modules) where !seen.insert(module).inserted {
        return module
    }
    return nil
}

public func compileProgram(source: String, named name: String = "Program.swift", packages: [DesignSystemPackage], system: SystemVersion? = nil, platform: TargetPlatform = .current) -> CompileResult {
    compileProgram(files: [SourceFile(name: name, content: source)], packages: packages, system: system, platform: platform)
}

private func isSwiftIdentifier(_ name: String) -> Bool {
    guard let first = name.unicodeScalars.first, first.isASCII, CharacterSet.letters.contains(first) || first == "_" else { return false }
    return name.unicodeScalars.allSatisfy { ($0.isASCII && CharacterSet.alphanumerics.contains($0)) || $0 == "_" }
}

private func isLanguageIdentifier(_ name: String) -> Bool {
    !name.isEmpty && name.count <= 32 && name.unicodeScalars.allSatisfy { ($0.isASCII && CharacterSet.alphanumerics.contains($0)) || $0 == "-" || $0 == "_" }
}

private func relativePath(of file: URL, in folder: URL) -> String {
    let fileComponents = file.standardizedFileURL.resolvingSymlinksInPath().pathComponents
    let folderComponents = folder.standardizedFileURL.resolvingSymlinksInPath().pathComponents
    guard fileComponents.starts(with: folderComponents) else { return file.lastPathComponent }
    return fileComponents.dropFirst(folderComponents.count).joined(separator: "/")
}
