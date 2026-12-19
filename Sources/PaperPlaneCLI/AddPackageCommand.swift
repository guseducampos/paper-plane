import Engine
import Foundation

private let automaticResourceExtensions: Set<String> = ["xcassets", "xcstrings", "lproj"]
private let localizedResourceExtensions: Set<String> = ["lproj", "xcstrings", "strings", "stringsdict"]
private let predefinedSourceFolders = ["Sources", "Source", "src", "srcs"]
private let dumpPackageTimeout: TimeInterval = 120

struct PackageImportFailure: Error, CustomStringConvertible {
    let description: String
}

private let knownTargetKeys: Set<String> = ["name", "type", "path", "exclude", "sources", "resources", "dependencies", "settings", "packageAccess"]

private struct ManifestTarget {
    let name: String
    let directory: URL
    let exclude: [String]
    let sources: [String]?
    let processed: [String]
    let copied: [String]
}

private struct ImportedPackage {
    let name: String
    let defaultLocalization: String?
    let system: SystemVersion
    let targets: [ManifestTarget]
}

func addPackage(fromSwiftPackage path: String, output: String?) -> Int32 {
    let packageRoot = URL(fileURLWithPath: path, isDirectory: true).standardizedFileURL
    let outputRoot = URL(fileURLWithPath: output ?? FileManager.default.currentDirectoryPath, isDirectory: true).standardizedFileURL
    let firstCreatedFolder = highestMissingFolder(of: outputRoot)
    var succeeded = false
    defer {
        if !succeeded, let firstCreatedFolder, holdsOnlyEmptyFolders(firstCreatedFolder) {
            try? FileManager.default.removeItem(at: firstCreatedFolder)
        }
    }
    do {
        let manifest = try dumpPackage(at: packageRoot)
        let imported = try importedPackage(from: manifest, root: packageRoot)
        let (name, region, targets) = (imported.name, imported.defaultLocalization, imported.targets)
        let destination = outputRoot.appending(path: "\(name).\(DesignSystemPackage.fileExtension)", directoryHint: .isDirectory)
        try requireReplaceable(destination)
        let staging = outputRoot.appending(path: ".\(name)-\(UUID().uuidString).\(DesignSystemPackage.fileExtension)", directoryHint: .isDirectory)
        defer { try? FileManager.default.removeItem(at: staging) }
        var warnings: [String] = []
        for target in targets {
            warnings += try copyTarget(target, into: staging)
        }
        if region == nil, hasLocalizedResources(staging) {
            throw PackageImportFailure(description: "\(name) has localized resources but no defaultLocalization, which SwiftPM requires")
        }
        let packageManifest = DesignSystemPackageManifest(name: name, defaultLocalization: region, modules: targets.map(\.name))
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        try FileManager.default.createDirectory(at: staging, withIntermediateDirectories: true)
        try encoder.encode(packageManifest).write(to: staging.appending(path: DesignSystemPackage.manifestName))
        for warning in warnings {
            printError("warning: \(warning)")
        }
        let package = try DesignSystemPackage(contentsOf: staging)
        try checkCompiles(package, system: imported.system)
        try FileManager.default.createDirectory(at: outputRoot, withIntermediateDirectories: true)
        try replace(destination, with: staging, in: outputRoot)
        let colors = package.resources.modules.reduce(0) { $0 + $1.colors.count }
        let images = package.resources.modules.reduce(0) { $0 + $1.images.count }
        succeeded = true
        print("wrote \(destination.path): \(package.manifest.modules.count) module\(package.manifest.modules.count == 1 ? "" : "s") (\(package.manifest.modules.joined(separator: ", "))), \(package.files.count) source files, \(colors) colors, \(images) images")
        return 0
    } catch {
        printError("\(error)")
        return 1
    }
}

private func dumpPackage(at root: URL) throws -> [String: Any] {
    let process = Process()
    process.executableURL = URL(fileURLWithPath: "/usr/bin/xcrun")
    process.arguments = ["swift", "package", "dump-package", "--package-path", root.path]
    let output = Pipe()
    let errorFile = FileManager.default.temporaryDirectory.appending(path: "paperplane-add-\(UUID().uuidString).stderr")
    FileManager.default.createFile(atPath: errorFile.path, contents: nil)
    defer { try? FileManager.default.removeItem(at: errorFile) }
    let errors = try FileHandle(forWritingTo: errorFile)
    process.standardOutput = output
    process.standardError = errors
    try process.run()
    let watchdog = DispatchWorkItem { if process.isRunning { process.terminate() } }
    DispatchQueue.global().asyncAfter(deadline: .now() + dumpPackageTimeout, execute: watchdog)
    let data = output.fileHandleForReading.readDataToEndOfFile()
    process.waitUntilExit()
    watchdog.cancel()
    try? errors.close()
    let errorText = (try? String(contentsOf: errorFile, encoding: .utf8)) ?? ""
    guard process.terminationStatus == 0, let manifest = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else {
        throw PackageImportFailure(description: "swift package dump-package failed for \(root.path):\n\(errorText)")
    }
    return manifest
}

private func importedPackage(from manifest: [String: Any], root: URL) throws -> ImportedPackage {
    guard let name = manifest["name"] as? String else { throw PackageImportFailure(description: "the manifest has no name") }
    guard isPlainName(name) else {
        throw PackageImportFailure(description: "the package name \(name.debugDescription) is not a plain name of letters, digits, underscores and hyphens")
    }
    try requireSwiftSixMode(manifest, name: name)
    if let dependencies = manifest["dependencies"] as? [Any], !dependencies.isEmpty {
        throw PackageImportFailure(description: "\(name) depends on other packages, which the engine does not load; a design-system package must be self-contained")
    }
    let targets = (manifest["targets"] as? [[String: Any]]) ?? []
    let byName = Dictionary(targets.compactMap { target in (target["name"] as? String).map { ($0, target) } }, uniquingKeysWith: { first, _ in first })
    let products = (manifest["products"] as? [[String: Any]]) ?? []
    var pending = products.filter { ($0["type"] as? [String: Any])?["library"] != nil }.flatMap { ($0["targets"] as? [String]) ?? [] }
    guard !pending.isEmpty else { throw PackageImportFailure(description: "\(name) has no library product") }
    var ordered: [String] = []
    while let next = pending.first {
        pending.removeFirst()
        guard !ordered.contains(next) else { continue }
        guard let target = byName[next] else { throw PackageImportFailure(description: "the library target \(next) is not declared") }
        ordered.append(next)
        pending += try localDependencies(of: target, named: next)
    }
    guard let system = macOSDeploymentTarget(of: manifest) else {
        throw PackageImportFailure(description: "\(name) declares no macOS platform; add platforms: [.macOS(.v26)], since SwiftPM's default deployment target has none of the SwiftUI the engine reads")
    }
    let sourceFolder = predefinedSourceFolders.first { isFolder(root.appending(path: $0)) } ?? "Sources"
    let imported = try ordered.map { try manifestTarget(byName[$0] ?? [:], named: $0, root: root, sourceFolder: sourceFolder) }
    return ImportedPackage(name: name, defaultLocalization: manifest["defaultLocalization"] as? String, system: system, targets: imported)
}

private func requireSwiftSixMode(_ manifest: [String: Any], name: String) throws {
    let tools = ((manifest["toolsVersion"] as? [String: Any])?["_version"] as? String) ?? "0"
    let major = Int(tools.split(separator: ".").first ?? "") ?? 0
    let modes = (manifest["swiftLanguageVersions"] as? [Any])?.compactMap { mode -> String? in
        if let text = mode as? String { return text }
        return (mode as? [String: Any]).flatMap { $0.keys.first }
    }
    let readsAsSwiftSix = modes.map { list in list.contains { $0 == "6" || $0.hasPrefix("v6") || $0.hasPrefix("6") } } ?? (major >= 6)
    guard readsAsSwiftSix else {
        throw PackageImportFailure(description: "\(name) is not built in the Swift 6 language mode, which is the only mode the engine reads")
    }
}

private func macOSDeploymentTarget(of manifest: [String: Any]) -> SystemVersion? {
    let platforms = (manifest["platforms"] as? [[String: Any]]) ?? []
    guard let version = platforms.first(where: { $0["platformName"] as? String == "macos" })?["version"] as? String else { return nil }
    let parts = version.split(separator: ".").compactMap { Int($0) }
    guard let major = parts.first else { return nil }
    return SystemVersion(major, parts.count > 1 ? parts[1] : 0)
}

private func localDependencies(of target: [String: Any], named name: String) throws -> [String] {
    try ((target["dependencies"] as? [[String: Any]]) ?? []).map { dependency in
        if let local = (dependency["byName"] ?? dependency["target"]) as? [Any], let dependencyName = local.first as? String {
            return dependencyName
        }
        throw PackageImportFailure(description: "\(name) depends on a product of another package, which the engine does not load")
    }
}

private func manifestTarget(_ target: [String: Any], named name: String, root: URL, sourceFolder: String) throws -> ManifestTarget {
    guard target["type"] as? String == "regular" else {
        throw PackageImportFailure(description: "\(name) is a \(target["type"] as? String ?? "special") target; the engine loads Swift library targets only")
    }
    if let settings = target["settings"] as? [Any], !settings.isEmpty {
        throw PackageImportFailure(description: "\(name) has build settings, which change how Swift reads it and which the engine does not apply")
    }
    if let unknown = target.keys.sorted().first(where: { !knownTargetKeys.contains($0) && !(target[$0] is NSNull) }) {
        throw PackageImportFailure(description: "\(name) uses the target setting \(unknown), which paperplane add does not read")
    }
    let relativePath = target["path"] as? String ?? "\(sourceFolder)/\(name)"
    let directory = root.appending(path: relativePath, directoryHint: .isDirectory).standardizedFileURL
    let resolvedRoot = root.resolvingSymlinksInPath().pathComponents
    guard directory.resolvingSymlinksInPath().pathComponents.starts(with: resolvedRoot), directory.resolvingSymlinksInPath().pathComponents.count > resolvedRoot.count else {
        throw PackageImportFailure(description: "\(name)'s path \(relativePath) leaves the package")
    }
    guard isFolder(directory) else {
        throw PackageImportFailure(description: "\(name)'s folder \(relativePath) does not exist, so SwiftPM would not find the target either")
    }
    let resources = (target["resources"] as? [[String: Any]]) ?? []
    func paths(for rule: String) -> [String] {
        resources.compactMap { resource in (resource["rule"] as? [String: Any])?[rule] != nil ? resource["path"] as? String : nil }
    }
    return ManifestTarget(
        name: name,
        directory: directory,
        exclude: (target["exclude"] as? [String]) ?? [],
        sources: target["sources"] as? [String],
        processed: paths(for: "process"),
        copied: paths(for: "copy") + paths(for: "embedInCode")
    )
}

private func copyTarget(_ target: ManifestTarget, into staging: URL) throws -> [String] {
    let manager = FileManager.default
    let sources = DesignSystemPackage.sourcesDirectory(of: target.name, in: staging)
    let resources = DesignSystemPackage.resourcesDirectory(of: target.name, in: staging)
    var warnings: [String] = []
    guard let enumerator = manager.enumerator(at: target.directory, includingPropertiesForKeys: [.isRegularFileKey, .isSymbolicLinkKey], options: [.skipsHiddenFiles]) else {
        throw PackageImportFailure(description: "cannot read \(target.directory.path)")
    }
    for case let url as URL in enumerator {
        let relative = relativePath(of: url, in: target.directory)
        if isInside(relative, any: target.exclude) {
            enumerator.skipDescendants()
            continue
        }
        let values = try url.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey])
        if values.isSymbolicLink == true {
            throw PackageImportFailure(description: "\(target.name)/\(relative) is a symbolic link, which a package may not hold")
        }
        guard values.isRegularFile == true else { continue }
        let destination: URL
        if isInside(relative, any: target.copied) {
            if isLocalizedResource(relative) {
                throw PackageImportFailure(description: "\(target.name)/\(relative) is a localized resource copied with .copy, which the engine does not read; process it with .process")
            }
            warnings.append("\(target.name)/\(relative) is a copied resource, which programs cannot read; it was left out")
            continue
        } else if isInside(relative, any: target.processed) || isAutomaticResource(relative) {
            destination = resources.appending(path: relative)
        } else if url.pathExtension == "swift", target.sources.map({ isInside(relative, any: $0) }) ?? true {
            destination = sources.appending(path: relative)
        } else {
            warnings.append("\(target.name)/\(relative) is neither source nor a declared resource; it was left out, as SwiftPM leaves it out")
            continue
        }
        try manager.createDirectory(at: destination.deletingLastPathComponent(), withIntermediateDirectories: true)
        try manager.copyItem(at: url, to: destination)
    }
    return warnings
}

private func isInside(_ relative: String, any paths: [String]) -> Bool {
    paths.contains { path in
        let trimmed = path.hasSuffix("/") ? String(path.dropLast()) : path
        return relative == trimmed || relative.hasPrefix(trimmed + "/")
    }
}

private func isLocalizedResource(_ relative: String) -> Bool {
    relative.split(separator: "/").contains { component in
        localizedResourceExtensions.contains((String(component) as NSString).pathExtension)
    }
}

private func isAutomaticResource(_ relative: String) -> Bool {
    relative.split(separator: "/").contains { component in
        automaticResourceExtensions.contains((String(component) as NSString).pathExtension)
    }
}

private func requireReplaceable(_ destination: URL) throws {
    guard FileManager.default.fileExists(atPath: destination.path) else { return }
    guard FileManager.default.fileExists(atPath: destination.appending(path: DesignSystemPackage.manifestName).path) else {
        throw PackageImportFailure(description: "\(destination.path) exists and is not a package paperplane wrote; move it away first")
    }
}

private func checkCompiles(_ package: DesignSystemPackage, system: SystemVersion) throws {
    let imports = package.manifest.modules.map { "import \($0)" }.joined(separator: "\n")
    let entry = SourceFile(name: "PackageCheck.swift", content: imports + "\n")
    guard case .rejected(let diagnostics) = compileProgram(files: [entry], packages: [package], system: system) else { return }
    let lines = diagnostics.map { diagnostic in
        "\(diagnostic.file ?? "?"):\(diagnostic.line):\(diagnostic.column): \(diagnostic.code.rawValue): \(diagnostic.item)\(diagnostic.alternative.map { " (\($0))" } ?? "")"
    }
    throw PackageImportFailure(description: "the engine cannot load the package:\n" + lines.joined(separator: "\n"))
}

private func relativePath(of file: URL, in folder: URL) -> String {
    let fileComponents = file.standardizedFileURL.resolvingSymlinksInPath().pathComponents
    let folderComponents = folder.standardizedFileURL.resolvingSymlinksInPath().pathComponents
    return fileComponents.dropFirst(folderComponents.count).joined(separator: "/")
}

private func isPlainName(_ name: String) -> Bool {
    !name.isEmpty && name.unicodeScalars.allSatisfy { ($0.isASCII && CharacterSet.alphanumerics.contains($0)) || $0 == "_" || $0 == "-" }
}

private func hasLocalizedResources(_ staging: URL) -> Bool {
    let enumerator = FileManager.default.enumerator(at: staging, includingPropertiesForKeys: nil)
    return enumerator?.contains { ["lproj", "xcstrings"].contains(($0 as? URL)?.pathExtension ?? "") } ?? false
}

private func replace(_ destination: URL, with staging: URL, in outputRoot: URL) throws {
    let manager = FileManager.default
    guard manager.fileExists(atPath: destination.path) else {
        try manager.moveItem(at: staging, to: destination)
        return
    }
    let previous = outputRoot.appending(path: ".previous-\(UUID().uuidString).\(DesignSystemPackage.fileExtension)", directoryHint: .isDirectory)
    try manager.moveItem(at: destination, to: previous)
    do {
        try manager.moveItem(at: staging, to: destination)
        try? manager.removeItem(at: previous)
    } catch {
        try? manager.moveItem(at: previous, to: destination)
        throw error
    }
}

private func isFolder(_ url: URL) -> Bool {
    var isDirectory: ObjCBool = false
    return FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory) && isDirectory.boolValue
}

private func highestMissingFolder(of folder: URL) -> URL? {
    var missing: URL?
    var current = folder
    while !FileManager.default.fileExists(atPath: current.path), current.pathComponents.count > 1 {
        missing = current
        current = current.deletingLastPathComponent()
    }
    return missing
}

private func holdsOnlyEmptyFolders(_ folder: URL) -> Bool {
    guard isFolder(folder) else { return false }
    let enumerator = FileManager.default.enumerator(at: folder, includingPropertiesForKeys: [.isDirectoryKey])
    return enumerator?.allSatisfy { ($0 as? URL).map(isFolder) ?? false } ?? true
}
