import Engine
import Foundation

private let automaticResourceExtensions: Set<String> = ["xcassets", "xcstrings", "lproj"]

struct PackageImportFailure: Error, CustomStringConvertible {
    let description: String
}

private struct ManifestTarget {
    let name: String
    let directory: URL
    let exclude: [String]
    let processed: [String]
    let copied: [String]
}

func addPackage(fromSwiftPackage path: String, output: String?) -> Int32 {
    let packageRoot = URL(fileURLWithPath: path, isDirectory: true).standardizedFileURL
    let outputRoot = URL(fileURLWithPath: output ?? FileManager.default.currentDirectoryPath, isDirectory: true).standardizedFileURL
    do {
        let manifest = try dumpPackage(at: packageRoot)
        let (name, region, targets) = try importedTargets(of: manifest, root: packageRoot)
        let destination = outputRoot.appending(path: "\(name).\(DesignSystemPackage.fileExtension)", directoryHint: .isDirectory)
        try requireReplaceable(destination)
        let staging = outputRoot.appending(path: ".\(name)-\(UUID().uuidString).\(DesignSystemPackage.fileExtension)", directoryHint: .isDirectory)
        defer { try? FileManager.default.removeItem(at: staging) }
        var warnings: [String] = []
        for target in targets {
            warnings += try copyTarget(target, into: staging)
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
        try checkCompiles(package)
        try? FileManager.default.removeItem(at: destination)
        try FileManager.default.createDirectory(at: outputRoot, withIntermediateDirectories: true)
        try FileManager.default.moveItem(at: staging, to: destination)
        let colors = package.resources.modules.reduce(0) { $0 + $1.colors.count }
        let images = package.resources.modules.reduce(0) { $0 + $1.images.count }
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
    let errors = Pipe()
    process.standardOutput = output
    process.standardError = errors
    try process.run()
    let data = output.fileHandleForReading.readDataToEndOfFile()
    let errorText = String(decoding: errors.fileHandleForReading.readDataToEndOfFile(), as: UTF8.self)
    process.waitUntilExit()
    guard process.terminationStatus == 0, let manifest = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else {
        throw PackageImportFailure(description: "swift package dump-package failed for \(root.path):\n\(errorText)")
    }
    return manifest
}

private func importedTargets(of manifest: [String: Any], root: URL) throws -> (String, String?, [ManifestTarget]) {
    guard let name = manifest["name"] as? String else { throw PackageImportFailure(description: "the manifest has no name") }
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
    let imported = try ordered.map { try manifestTarget(byName[$0] ?? [:], named: $0, root: root) }
    return (name, manifest["defaultLocalization"] as? String, imported)
}

private func localDependencies(of target: [String: Any], named name: String) throws -> [String] {
    try ((target["dependencies"] as? [[String: Any]]) ?? []).map { dependency in
        if let local = (dependency["byName"] ?? dependency["target"]) as? [Any], let dependencyName = local.first as? String {
            return dependencyName
        }
        throw PackageImportFailure(description: "\(name) depends on a product of another package, which the engine does not load")
    }
}

private func manifestTarget(_ target: [String: Any], named name: String, root: URL) throws -> ManifestTarget {
    guard target["type"] as? String == "regular" else {
        throw PackageImportFailure(description: "\(name) is a \(target["type"] as? String ?? "special") target; the engine loads Swift library targets only")
    }
    if let settings = target["settings"] as? [Any], !settings.isEmpty {
        throw PackageImportFailure(description: "\(name) has build settings, which change how Swift reads it and which the engine does not apply")
    }
    let relativePath = target["path"] as? String ?? "Sources/\(name)"
    let directory = root.appending(path: relativePath, directoryHint: .isDirectory).standardizedFileURL
    guard directory.path.hasPrefix(root.path + "/") else {
        throw PackageImportFailure(description: "\(name)'s path \(relativePath) leaves the package")
    }
    let resources = (target["resources"] as? [[String: Any]]) ?? []
    func paths(for rule: String) -> [String] {
        resources.compactMap { resource in (resource["rule"] as? [String: Any])?[rule] != nil ? resource["path"] as? String : nil }
    }
    return ManifestTarget(
        name: name,
        directory: directory,
        exclude: (target["exclude"] as? [String]) ?? [],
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
            warnings.append("\(target.name)/\(relative) is a copied resource, which programs cannot read; it was left out")
            continue
        } else if isInside(relative, any: target.processed) || isAutomaticResource(relative) {
            destination = resources.appending(path: relative)
        } else if url.pathExtension == "swift" {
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

private func isAutomaticResource(_ relative: String) -> Bool {
    relative.split(separator: "/").contains { component in
        automaticResourceExtensions.contains((String(component) as NSString).pathExtension)
    }
}

private func requireReplaceable(_ destination: URL) throws {
    guard FileManager.default.fileExists(atPath: destination.path) else { return }
    guard FileManager.default.fileExists(atPath: destination.appending(path: DesignSystemPackage.manifestName).path) else {
        throw PackageImportFailure(description: "\(destination.path) exists and is not a package dui wrote; move it away first")
    }
}

private func checkCompiles(_ package: DesignSystemPackage) throws {
    let imports = package.manifest.modules.map { "import \($0)" }.joined(separator: "\n")
    let entry = SourceFile(name: "PackageCheck.swift", content: imports + "\n")
    guard case .rejected(let diagnostics) = compileProgram(files: [entry], packages: [package]) else { return }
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
