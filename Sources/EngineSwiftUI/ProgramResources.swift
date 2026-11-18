import Foundation
import SwiftUI

public let programResourceBundle: Bundle = bundleWithoutResources()

private func bundleWithoutResources() -> Bundle {
    let parents = [FileManager.default.temporaryDirectory, URL(fileURLWithPath: NSTemporaryDirectory(), isDirectory: true)]
    for parent in parents {
        if let bundle = freshEmptyBundle(in: parent) { return bundle }
    }
    return Bundle(url: URL(fileURLWithPath: "/", isDirectory: true)) ?? Bundle(for: ImageRenderer<EmptyView>.self)
}

private func freshEmptyBundle(in parent: URL) -> Bundle? {
    let directory = parent.appending(path: "DynamicUI-NoResources-\(UUID().uuidString).bundle", directoryHint: .isDirectory)
    guard (try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)) != nil else { return nil }
    return Bundle(url: directory)
}

func programImageResource(_ name: String) -> ImageResource {
    ImageResource(name: name, bundle: programResourceBundle)
}

func isolatedText(_ key: LocalizedStringKey) -> Text {
    Text(key, tableName: nil, bundle: programResourceBundle)
}

func isolatedResource(_ value: String.LocalizationValue) -> LocalizedStringResource {
    LocalizedStringResource(value, bundle: .atURL(programResourceBundle.bundleURL))
}
