import Foundation
import SwiftUI

let emptyResourceBundlePrefix = "DynamicUI-NoResources-"

let emptyResourceBundleDirectory = FileManager.default.temporaryDirectory.appending(
    path: "\(emptyResourceBundlePrefix)\(UUID().uuidString).bundle",
    directoryHint: .isDirectory
)

struct ResourcelessBundle {
    let bundle: Bundle
    let directory: URL
}

let programResources: ResourcelessBundle = bundleWithoutResources()

public var programResourceBundle: Bundle { programResources.bundle }

private func bundleWithoutResources() -> ResourcelessBundle {
    if recreateEmptyResourceBundleIfMissing(), let bundle = Bundle(url: emptyResourceBundleDirectory) {
        return ResourcelessBundle(bundle: bundle, directory: emptyResourceBundleDirectory)
    }
    for path in directoriesWithoutResources {
        let directory = URL(fileURLWithPath: path, isDirectory: true)
        if let bundle = Bundle(url: directory) { return ResourcelessBundle(bundle: bundle, directory: directory) }
    }
    preconditionFailure("no directory without resources exists for the program bundle")
}

private let directoriesWithoutResources = ["/var/empty", "/"]

@discardableResult
func recreateEmptyResourceBundleIfMissing(at directory: URL = emptyResourceBundleDirectory) -> Bool {
    if isEmptyDirectory(directory) { return true }
    try? FileManager.default.removeItem(at: directory)
    try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    return isEmptyDirectory(directory)
}

private func isEmptyDirectory(_ directory: URL) -> Bool {
    (try? FileManager.default.contentsOfDirectory(atPath: directory.path))?.isEmpty == true
}

func programImageResource(_ name: String) -> ImageResource {
    ImageResource(name: name, bundle: programResourceBundle)
}

func isolatedText(_ key: LocalizedStringKey) -> Text {
    Text(key, tableName: nil, bundle: programResourceBundle)
}

func isolatedResource(_ value: String.LocalizationValue) -> LocalizedStringResource {
    isolatedResource(value, in: programResources)
}

func isolatedResource(_ value: String.LocalizationValue, in resources: ResourcelessBundle) -> LocalizedStringResource {
    if resources.directory.lastPathComponent.hasPrefix(emptyResourceBundlePrefix) {
        recreateEmptyResourceBundleIfMissing(at: resources.directory)
    }
    return LocalizedStringResource(value, bundle: .atURL(resources.directory))
}

struct SystemStringTable: Sendable {
    let bundleIdentifier: String
    let table: String
}

#if os(iOS)
let systemTitleTables = [SystemStringTable(bundleIdentifier: "com.apple.UIKitCore", table: "Localizable")]
#else
let systemTitleTables = [
    SystemStringTable(bundleIdentifier: "com.apple.AppKit", table: "Common"),
    SystemStringTable(bundleIdentifier: "com.apple.SwiftUI", table: "Localizable"),
]
#endif

func systemLocalizedTitle(_ key: String, localization: String? = nil) -> String {
    for source in systemTitleTables {
        guard let bundle = Bundle(identifier: source.bundleIdentifier) else { continue }
        let value = localization.map { bundle.localizedString(forKey: key, value: nil, table: source.table, localizations: [Locale.Language(identifier: $0)]) }
            ?? bundle.localizedString(forKey: key, value: nil, table: source.table)
        if value != key { return value }
    }
    return key
}

func systemTitle(_ key: String) -> Text {
    Text(verbatim: systemLocalizedTitle(key))
}
