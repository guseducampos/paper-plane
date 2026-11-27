import Foundation
import Synchronization

private let coreFoundationIdentifier = "com.apple.CoreFoundation"
private let foundationIdentifier = "com.apple.Foundation"
private let fallbackKey = #"The operation couldn\U2019t be completed. (%@ error %ld.)"#

func foundationFallbackText(domain: String, code: Int) -> String {
    guard let format = systemString(fallbackKey, table: "Error", bundle: coreFoundationIdentifier) else {
        return NSError(domain: domain, code: code).localizedDescription
    }
    return String(format: format, domain, code)
}

func foundationErrorText(of error: any Error) -> String {
    let bridged = error as NSError
    if bridged.userInfo[NSLocalizedDescriptionKey] == nil, bridged.domain == NSCocoaErrorDomain,
       let text = systemString("Err\(bridged.code)", table: "FoundationErrors", bundle: foundationIdentifier) {
        return text
    }
    if bridged.userInfo.isEmpty {
        return foundationFallbackText(domain: bridged.domain, code: bridged.code)
    }
    return error.localizedDescription
}

private let loadedTables = Mutex<[String: [String: String]]>([:])

private func systemString(_ key: String, table: String, bundle identifier: String) -> String? {
    let name = "\(identifier)/\(table)"
    if let cached = loadedTables.withLock({ $0[name] }) { return cached[key] }
    let strings = preferredStrings(table: table, bundle: identifier)
    loadedTables.withLock { $0[name] = strings }
    return strings[key]
}

private func preferredStrings(table: String, bundle identifier: String) -> [String: String] {
    guard let url = Bundle(identifier: identifier)?.url(forResource: table, withExtension: "loctable"),
          let data = try? Data(contentsOf: url),
          let languages = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any] else { return [:] }
    let tables = languages.compactMapValues { entries in (entries as? [String: Any])?.compactMapValues { $0 as? String } }
    guard let language = Bundle.preferredLocalizations(from: Array(tables.keys), forPreferences: Locale.preferredLanguages).first else { return [:] }
    return tables[language] ?? [:]
}
