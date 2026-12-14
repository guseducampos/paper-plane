import Engine
import Foundation

struct LibraryInputs {
    var files: [String] = []
    var modules: [String] = []
    var packages: [String] = []

    var isEmpty: Bool {
        files.isEmpty && modules.isEmpty && packages.isEmpty
    }
}

func readPackages(_ paths: [String]) -> [DesignSystemPackage]? {
    var loaded: [DesignSystemPackage] = []
    for path in paths {
        do {
            loaded.append(try DesignSystemPackage(contentsOf: URL(fileURLWithPath: path, isDirectory: true)))
        } catch {
            printError("\(error)")
            return nil
        }
    }
    return loaded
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
        guard moduleHasResources(root) else { continue }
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

func readAllResources(_ inputs: LibraryInputs, packages: [DesignSystemPackage]) -> PackageResourceSet? {
    guard let modules = readModuleResources(inputs.modules) else { return nil }
    return PackageResourceSet(packages.flatMap(\.resources.modules) + modules.modules)
}

func refuseRepeatedModules(packages: [DesignSystemPackage], moduleDirectories: [String]) -> Bool {
    var seen: Set<String> = []
    let names = packages.flatMap(\.manifest.modules) + moduleDirectories.map { URL(fileURLWithPath: $0, isDirectory: true).standardizedFileURL.lastPathComponent }
    for name in names where !seen.insert(name).inserted {
        printError("module \(name) is given twice, by two packages or by a package and --module; give each module its own name")
        return true
    }
    return false
}
