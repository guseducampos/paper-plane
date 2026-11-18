import Foundation
import SwiftUI

let emptyResourceBundlePrefix = "DynamicUI-NoResources-"

let emptyResourceBundleDirectory = FileManager.default.temporaryDirectory.appending(
    path: "\(emptyResourceBundlePrefix)\(UUID().uuidString).bundle",
    directoryHint: .isDirectory
)

public let programResourceBundle: Bundle = bundleWithoutResources()

private func bundleWithoutResources() -> Bundle {
    if recreateEmptyResourceBundleIfMissing(), let bundle = Bundle(url: emptyResourceBundleDirectory) { return bundle }
    if let bundle = Bundle(url: URL(fileURLWithPath: "/var/empty", isDirectory: true)) { return bundle }
    return Bundle(url: URL(fileURLWithPath: "/", isDirectory: true)) ?? Bundle(url: FileManager.default.temporaryDirectory) ?? Bundle()
}

@discardableResult
func recreateEmptyResourceBundleIfMissing() -> Bool {
    if isEmptyDirectory(emptyResourceBundleDirectory) { return true }
    try? FileManager.default.removeItem(at: emptyResourceBundleDirectory)
    try? FileManager.default.createDirectory(at: emptyResourceBundleDirectory, withIntermediateDirectories: true)
    return isEmptyDirectory(emptyResourceBundleDirectory)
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
    if programResourceBundle.bundleURL.standardizedFileURL.path == emptyResourceBundleDirectory.standardizedFileURL.path {
        recreateEmptyResourceBundleIfMissing()
    }
    return LocalizedStringResource(value, bundle: .atURL(programResourceBundle.bundleURL))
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
