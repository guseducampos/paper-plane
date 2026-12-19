import CryptoKit
import EngineBytecode
import Foundation
import ImageIO

public struct PackageResourceIssue: Error, Sendable, Equatable, CustomStringConvertible {
    public let file: String
    public let reason: String

    public var description: String {
        "\(file): \(reason)"
    }
}

public struct PackageResourceLoadResult: Sendable {
    public let resources: ModuleResources
    public let issues: [PackageResourceIssue]
}

private let supportedImageExtensions: Set<String> = ["png", "jpg", "jpeg"]
private let looseImageExtensions: Set<String> = ["png", "jpg", "jpeg", "pdf", "svg", "heic", "gif", "tiff"]
private let maximumAssetImagePixels = 4096 * 4096
private let stringsBundleFormat = "1"
private let completedBundleMarker = "Contents/PaperPlane-complete"

public func moduleHasResources(_ directory: URL) -> Bool {
    let enumerator = FileManager.default.enumerator(at: directory, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles])
    return enumerator?.contains { item in
        guard let url = item as? URL else { return false }
        return ["xcassets", "xcstrings", "lproj", "strings", "stringsdict"].contains(url.pathExtension) || looseImageExtensions.contains(url.pathExtension.lowercased())
    } ?? false
}
private let supportedColorSpaces: [String: AssetColorSpace] = ["srgb": .sRGB, "display-p3": .displayP3]

public func loadModuleResources(module: String, from directory: URL, developmentRegion: String? = nil, cacheRoot: URL? = nil) throws -> PackageResourceLoadResult {
    var reader = ModuleResourceReader(root: directory)
    reader.read()
    let bundle = try writeStringsBundle(
        module: module,
        tables: reader.tables,
        developmentRegion: developmentRegion ?? reader.sourceLanguage ?? "en",
        cacheRoot: cacheRoot ?? FileManager.default.temporaryDirectory.appending(path: "PaperPlane-Packages", directoryHint: .isDirectory)
    )
    let resources = ModuleResources(module: module, bundleDirectory: bundle, colors: reader.colors, images: reader.images)
    return PackageResourceLoadResult(resources: resources, issues: reader.issues)
}

private struct ModuleResourceReader {
    let root: URL
    var colors: [String: AssetColor] = [:]
    var images: [String: AssetImage] = [:]
    var tables: [String: [String: [String: String]]] = [:]
    var issues: [PackageResourceIssue] = []
    var sourceLanguage: String?

    init(root: URL) {
        self.root = root
    }

    mutating func read() {
        for url in children(of: root) {
            readItem(url)
        }
    }

    private mutating func readItem(_ url: URL) {
        switch url.pathExtension {
        case "swift":
            return
        case "xcassets":
            readCatalogFolder(url)
        case "xcstrings":
            readStringCatalog(url)
        case "lproj":
            readLocalizationFolder(url)
        case "strings", "stringsdict":
            issue(url, "a .\(url.pathExtension) file outside an .lproj folder, which the engine does not read; put it in a folder such as en.lproj")
        default:
            if isDirectory(url) {
                for child in children(of: url) { readItem(child) }
            } else if looseImageExtensions.contains(url.pathExtension.lowercased()) {
                issue(url, "a loose image file, which the engine does not read; put it in an image set of an asset catalog")
            }
        }
    }

    private mutating func readCatalogFolder(_ folder: URL) {
        for item in children(of: folder) where isDirectory(item) {
            let name = item.deletingPathExtension().lastPathComponent
            switch item.pathExtension {
            case "colorset": readColorSet(item, named: name)
            case "imageset": readImageSet(item, named: name)
            case "":
                if contents(of: item)?["properties"].flatMap({ ($0 as? [String: Any])?["provides-namespace"] as? Bool }) == true {
                    issue(item, "a folder that provides a namespace, whose assets the engine would name differently")
                } else {
                    readCatalogFolder(item)
                }
            default:
                issue(item, "a .\(item.pathExtension) asset, which the engine does not read; it reads color sets and image sets")
            }
        }
    }

    private mutating func readColorSet(_ folder: URL, named name: String) {
        guard claim(name, folder) else { return }
        guard let entries = contents(of: folder)?["colors"] as? [[String: Any]] else {
            issue(folder, "a color set without colors")
            return
        }
        var any: AssetColorComponents?
        var light: AssetColorComponents?
        var dark: AssetColorComponents?
        let knownKeys: Set<String> = ["idiom", "color", "appearances"]
        for entry in entries {
            guard (entry["idiom"] as? String ?? "universal") == "universal", entry.keys.allSatisfy(knownKeys.contains) else {
                issue(folder, "a color for one device, gamut, locale or size, which the engine does not read; it reads universal colors only")
                return
            }
            guard let components = colorComponents(entry["color"], in: folder) else { return }
            let appearance = luminosity(of: entry, in: folder)
            let earlier: AssetColorComponents?? = switch appearance {
            case .some(.none): any
            case .some(.some("light")): light
            case .some(.some("dark")): dark
            default: nil
            }
            guard let earlier else { return }
            guard earlier == nil else {
                issue(folder, "two colors for one appearance")
                return
            }
            switch appearance {
            case .some(.none): any = components
            case .some(.some("light")): light = components
            default: dark = components
            }
        }
        guard let resolved = light ?? any else {
            issue(folder, "a color set without a color for any appearance")
            return
        }
        colors[name] = AssetColor(any: resolved, dark: dark)
    }

    private mutating func luminosity(of entry: [String: Any], in folder: URL) -> String?? {
        guard let appearances = entry["appearances"] as? [[String: Any]], !appearances.isEmpty else { return .some(nil) }
        guard appearances.count == 1, appearances[0]["appearance"] as? String == "luminosity",
              let value = appearances[0]["value"] as? String, value == "light" || value == "dark" else {
            issue(folder, "a color for an appearance other than light or dark, such as high contrast")
            return nil
        }
        return .some(value)
    }

    private mutating func colorComponents(_ value: Any?, in folder: URL) -> AssetColorComponents? {
        guard let color = value as? [String: Any], let spaceName = color["color-space"] as? String,
              let components = color["components"] as? [String: Any] else {
            issue(folder, "a system or reference color, which the engine does not read; give the components")
            return nil
        }
        guard let space = supportedColorSpaces[spaceName] else {
            issue(folder, "the color space \(spaceName); the engine reads srgb and display-p3")
            return nil
        }
        guard let red = component(components["red"]), let green = component(components["green"]), let blue = component(components["blue"]),
              let alpha = component(components["alpha"] ?? "1.000") else {
            issue(folder, "color components the engine cannot read")
            return nil
        }
        guard [red, green, blue, alpha].allSatisfy({ (0...1).contains($0) }) else {
            issue(folder, "a component outside 0 to 1, which only an extended color space allows")
            return nil
        }
        return AssetColorComponents(space: space, red: red, green: green, blue: blue, alpha: alpha)
    }

    private func component(_ value: Any?) -> Double? {
        if let number = value as? Double { return number }
        guard let text = (value as? String)?.trimmingCharacters(in: .whitespaces), !text.isEmpty else { return nil }
        if text.lowercased().hasPrefix("0x") {
            return UInt8(text.dropFirst(2), radix: 16).map { Double($0) / 255 }
        }
        if text.contains(".") {
            return Double(text)
        }
        return UInt8(text).map { Double($0) / 255 }
    }

    private mutating func readImageSet(_ folder: URL, named name: String) {
        guard claim(name, folder) else { return }
        guard let description = contents(of: folder), let entries = description["images"] as? [[String: Any]] else {
            issue(folder, "an image set without images")
            return
        }
        let properties = description["properties"] as? [String: Any] ?? [:]
        let knownProperties: Set<String> = ["template-rendering-intent"]
        if let unknown = properties.keys.sorted().first(where: { !knownProperties.contains($0) }) {
            issue(folder, "the image set property \(unknown), which the engine does not read")
            return
        }
        let intent = properties["template-rendering-intent"] as? String ?? "default"
        guard let renderingIntent = AssetRenderingIntent(rawValue: intent) else {
            issue(folder, "the rendering intent \(intent); the engine reads template and original")
            return
        }
        var variants: [AssetImageVariant] = []
        for entry in entries {
            guard let filename = entry["filename"] as? String else { continue }
            let knownKeys: Set<String> = ["filename", "idiom", "scale"]
            if let unknown = entry.keys.sorted().first(where: { !knownKeys.contains($0) }) {
                issue(folder, "an image with \(unknown), such as an appearance, a size class or a locale, which the engine does not read")
                return
            }
            guard (entry["idiom"] as? String ?? "universal") == "universal" else {
                issue(folder, "an image for one device; the engine reads universal images only")
                return
            }
            let file = folder.appending(path: filename)
            guard supportedImageExtensions.contains(file.pathExtension.lowercased()) else {
                issue(folder, "the image file \(filename); the engine reads PNG and JPEG images")
                return
            }
            let scaleText = entry["scale"] as? String ?? "1x"
            guard let scale = Int(scaleText.dropLast()), scaleText.hasSuffix("x"), (1...3).contains(scale) else {
                issue(folder, "the scale \(scaleText); the engine reads 1x, 2x and 3x")
                return
            }
            guard FileManager.default.fileExists(atPath: file.path) else {
                issue(folder, "the missing image file \(filename)")
                return
            }
            if let problem = imageFileProblem(file) {
                issue(folder, "the image file \(filename), \(problem)")
                return
            }
            variants.append(AssetImageVariant(scale: scale, file: file))
        }
        guard !variants.isEmpty, Set(variants.map(\.scale)).count == variants.count else {
            issue(folder, variants.isEmpty ? "an image set without image files" : "an image set with two images for one scale")
            return
        }
        images[name] = AssetImage(variants: variants, renderingIntent: renderingIntent)
    }

    private mutating func readStringCatalog(_ file: URL) {
        guard let data = try? Data(contentsOf: file), let catalog = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
              let strings = catalog["strings"] as? [String: Any] else {
            issue(file, "a string catalog the engine cannot read")
            return
        }
        let table = file.deletingPathExtension().lastPathComponent
        let sourceLanguage = catalog["sourceLanguage"] as? String ?? "en"
        guard isLocalizationIdentifier(sourceLanguage) else {
            issue(file, "the source language \(sourceLanguage.debugDescription), which is not a language identifier")
            return
        }
        self.sourceLanguage = self.sourceLanguage ?? sourceLanguage
        for key in strings.keys.sorted() {
            let entry = strings[key] as? [String: Any] ?? [:]
            if entry["shouldTranslate"] as? Bool == false { continue }
            let localizations = entry["localizations"] as? [String: Any] ?? [:]
            if localizations[sourceLanguage] == nil {
                tables[sourceLanguage, default: [:]][table, default: [:]][key] = key
            }
            for language in localizations.keys.sorted() {
                guard isLocalizationIdentifier(language) else {
                    issue(file, "the localization \(language.debugDescription), which is not a language identifier")
                    continue
                }
                guard let localization = localizations[language] as? [String: Any],
                      let unit = localization["stringUnit"] as? [String: Any], let value = unit["value"] as? String,
                      localization.keys.allSatisfy({ $0 == "stringUnit" }) else {
                    issue(file, "the string \(key) in \(language), whose plural or device variations the engine does not read")
                    continue
                }
                tables[language, default: [:]][table, default: [:]][key] = value
            }
        }
    }

    private mutating func readLocalizationFolder(_ folder: URL) {
        let language = folder.deletingPathExtension().lastPathComponent
        guard isLocalizationIdentifier(language) else {
            issue(folder, "the localization folder \(folder.lastPathComponent), whose name is not a language identifier")
            return
        }
        for file in children(of: folder) {
            guard file.pathExtension == "strings" else {
                issue(file, "a localized .\(file.pathExtension) file; the engine reads .strings files")
                continue
            }
            guard let data = try? Data(contentsOf: file),
                  let table = (try? PropertyListSerialization.propertyList(from: data, format: nil)) as? [String: String] else {
                issue(file, "a .strings file the engine cannot read")
                continue
            }
            tables[language, default: [:]][file.deletingPathExtension().lastPathComponent, default: [:]].merge(table) { _, new in new }
        }
    }

    private func imageFileProblem(_ file: URL) -> String? {
        guard let source = CGImageSourceCreateWithURL(file as CFURL, nil), CGImageSourceGetCount(source) == 1,
              let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any],
              let width = properties[kCGImagePropertyPixelWidth] as? Int, let height = properties[kCGImagePropertyPixelHeight] as? Int,
              width > 0, height > 0 else {
            return "which is not one image the engine can decode"
        }
        guard width <= 4096, height <= 4096, width * height <= maximumAssetImagePixels else {
            return "which is larger than 4096 by 4096 pixels"
        }
        if let orientation = properties[kCGImagePropertyOrientation] as? Int, orientation != 1 {
            return "whose orientation the engine does not apply"
        }
        let decoding = [kCGImageSourceShouldCacheImmediately: true] as CFDictionary
        guard CGImageSourceCreateImageAtIndex(source, 0, decoding) != nil, CGImageSourceGetStatusAtIndex(source, 0) == .statusComplete else {
            return "whose image data does not decode completely"
        }
        return nil
    }

    private mutating func claim(_ name: String, _ folder: URL) -> Bool {
        guard colors[name] == nil, images[name] == nil else {
            issue(folder, "a second asset named \(name)")
            return false
        }
        return true
    }

    private mutating func issue(_ url: URL, _ reason: String) {
        let relative = url.path.hasPrefix(root.path) ? String(url.path.dropFirst(root.path.count + 1)) : url.lastPathComponent
        issues.append(PackageResourceIssue(file: relative, reason: reason))
    }

    private func contents(of folder: URL) -> [String: Any]? {
        guard let data = try? Data(contentsOf: folder.appending(path: "Contents.json")) else { return nil }
        return (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
    }

    private func children(of folder: URL) -> [URL] {
        let items = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: [.isDirectoryKey], options: [.skipsHiddenFiles])) ?? []
        return items.sorted { $0.lastPathComponent < $1.lastPathComponent }
    }

    private func isDirectory(_ url: URL) -> Bool {
        (try? url.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true
    }
}

private func writeStringsBundle(module: String, tables: [String: [String: [String: String]]], developmentRegion: String, cacheRoot: URL) throws -> URL {
    var hasher = SHA256()
    hasher.update(data: Data("\(stringsBundleFormat)\n\(module)\n\(developmentRegion)\n".utf8))
    for language in tables.keys.sorted() {
        for table in (tables[language] ?? [:]).keys.sorted() {
            for (key, value) in (tables[language]?[table] ?? [:]).sorted(by: { $0.key < $1.key }) {
                hasher.update(data: Data("\(language)\u{0}\(table)\u{0}\(key)\u{0}\(value)\u{0}".utf8))
            }
        }
    }
    let digest = hasher.finalize().prefix(12).map { String(format: "%02x", $0) }.joined()
    guard isModuleIdentifier(module) else { throw PackageResourceIssue(file: module, reason: "a module name that is not a Swift identifier") }
    let bundle = cacheRoot.appending(path: "\(module)-\(digest).bundle", directoryHint: .isDirectory)
    let manager = FileManager.default
    if manager.fileExists(atPath: bundle.appending(path: completedBundleMarker).path) {
        return bundle
    }
    moveAside(bundle, in: cacheRoot)
    let staging = cacheRoot.appending(path: ".staging-\(UUID().uuidString).bundle", directoryHint: .isDirectory)
    let resources = staging.appending(path: "Contents/Resources", directoryHint: .isDirectory)
    try manager.createDirectory(at: resources, withIntermediateDirectories: true)
    let info: [String: Any] = [
        "CFBundleDevelopmentRegion": developmentRegion,
        "CFBundleIdentifier": "paperplane.package.\(module)",
        "CFBundleInfoDictionaryVersion": "6.0",
        "CFBundlePackageType": "BNDL",
    ]
    try PropertyListSerialization.data(fromPropertyList: info, format: .xml, options: 0).write(to: staging.appending(path: "Contents/Info.plist"))
    for (language, languageTables) in tables {
        let folder = resources.appending(path: "\(language).lproj", directoryHint: .isDirectory)
        try manager.createDirectory(at: folder, withIntermediateDirectories: true)
        for (table, strings) in languageTables {
            try PropertyListSerialization.data(fromPropertyList: strings, format: .xml, options: 0).write(to: folder.appending(path: "\(table).strings"))
        }
    }
    try Data().write(to: staging.appending(path: completedBundleMarker))
    if (try? manager.moveItem(at: staging, to: bundle)) != nil {
        return bundle
    }
    if manager.fileExists(atPath: bundle.appending(path: completedBundleMarker).path) {
        try? manager.removeItem(at: staging)
        return bundle
    }
    return staging
}

private func isLocalizationIdentifier(_ name: String) -> Bool {
    !name.isEmpty && name.count <= 32 && name.unicodeScalars.allSatisfy { ($0.isASCII && CharacterSet.alphanumerics.contains($0)) || $0 == "-" || $0 == "_" }
}

private func isModuleIdentifier(_ name: String) -> Bool {
    guard let first = name.unicodeScalars.first, first.isASCII, CharacterSet.letters.contains(first) || first == "_" else { return false }
    return name.unicodeScalars.allSatisfy { ($0.isASCII && CharacterSet.alphanumerics.contains($0)) || $0 == "_" }
}

private func moveAside(_ unfinished: URL, in cacheRoot: URL) {
    let manager = FileManager.default
    guard manager.fileExists(atPath: unfinished.path) else { return }
    let stale = cacheRoot.appending(path: ".stale-\(UUID().uuidString).bundle", directoryHint: .isDirectory)
    guard (try? manager.moveItem(at: unfinished, to: stale)) != nil else { return }
    try? manager.removeItem(at: stale)
}
