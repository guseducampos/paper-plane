import Engine
import Foundation

struct LibraryInputs {
    var files: [String] = []
    var modules: [String] = []

    var isEmpty: Bool {
        files.isEmpty && modules.isEmpty
    }
}

func readModules(_ directories: [String]) -> [SourceFile]? {
    var collected: [SourceFile] = []
    for directory in directories {
        let root = URL(fileURLWithPath: directory, isDirectory: true).standardizedFileURL
        let name = root.lastPathComponent
        guard let paths = swiftFiles(under: root), !paths.isEmpty else {
            printError("--module \(directory) holds no .swift files")
            return nil
        }
        for path in paths {
            guard let content = readSource(path) else { return nil }
            collected.append(SourceFile(name: path, content: content, module: name))
        }
    }
    return collected
}

private func swiftFiles(under root: URL) -> [String]? {
    guard let enumerator = FileManager.default.enumerator(at: root, includingPropertiesForKeys: [.isRegularFileKey]) else { return nil }
    return enumerator.compactMap { $0 as? URL }.filter { $0.pathExtension == "swift" && $0.lastPathComponent != "Package.swift" }.map(\.path).sorted()
}

func readModuleResources(_ directories: [String]) -> PackageResourceSet? {
    var modules: [ModuleResources] = []
    for directory in directories {
        let root = URL(fileURLWithPath: directory, isDirectory: true).standardizedFileURL
        guard hasResourceFiles(under: root) else { continue }
        do {
            let loaded = try loadModuleResources(module: root.lastPathComponent, from: root)
            for issue in loaded.issues {
                printError("\(directory)/\(issue.file): \(issue.reason)")
            }
            guard loaded.issues.isEmpty else { return nil }
            modules.append(loaded.resources)
        } catch {
            printError("cannot read the resources of \(directory): \(error)")
            return nil
        }
    }
    return PackageResourceSet(modules)
}

private func hasResourceFiles(under root: URL) -> Bool {
    let enumerator = FileManager.default.enumerator(at: root, includingPropertiesForKeys: [.isRegularFileKey], options: [.skipsHiddenFiles])
    return enumerator?.contains { item in
        guard let url = item as? URL else { return false }
        return url.pathExtension != "swift" && (try? url.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile) == true
    } ?? false
}
