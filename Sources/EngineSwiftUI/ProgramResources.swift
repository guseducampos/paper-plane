import Foundation
import SwiftUI

let emptyResourceBundleName = "DynamicUI-NoResources.bundle"

let emptyResourceBundleDirectory = FileManager.default.temporaryDirectory.appending(path: emptyResourceBundleName, directoryHint: .isDirectory)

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
