@testable import EngineSwiftUI
import Foundation
import Testing

@Suite(.serialized)
struct ProgramResourceTests {
    @Test("The program bundle is one empty folder for the process, not the host's bundle")
    func theProgramBundleIsOneEmptyFolder() {
        #expect(programResourceBundle.bundleURL.standardizedFileURL.path == emptyResourceBundleDirectory.standardizedFileURL.path)
        #expect(programResourceBundle.bundleURL != Bundle.main.bundleURL)
        #expect(emptyResourceBundleDirectory.lastPathComponent.hasPrefix(emptyResourceBundlePrefix))
    }

    @Test("Deleting the empty bundle's folder while a program runs leaves lookups missing every host resource")
    func deletingTheFolderKeepsLookupsEmpty() throws {
        _ = programResourceBundle
        try FileManager.default.removeItem(at: emptyResourceBundleDirectory)
        let resource = isolatedResource("Search")
        #expect(FileManager.default.fileExists(atPath: emptyResourceBundleDirectory.path), "the folder was not recreated")
        #expect(String(describing: resource.bundle).contains(emptyResourceBundleDirectory.lastPathComponent))
        #expect(String(localized: resource) == "Search")
        #expect(programResourceBundle.localizedString(forKey: "Search", value: nil, table: nil) == "Search")
    }

    @Test("A file left in the empty bundle's folder is cleared before a lookup")
    func aFileLeftInTheFolderIsCleared() throws {
        _ = programResourceBundle
        let planted = emptyResourceBundleDirectory.appending(path: "Localizable.strings")
        try Data("\"Search\" = \"PLANTED\";".utf8).write(to: planted)
        let resource = isolatedResource("Search")
        #expect(!FileManager.default.fileExists(atPath: planted.path), "the planted file stayed")
        #expect(String(localized: resource) == "Search")
    }

    @Test(
        "Engine-drawn titles come from the system frameworks' own tables, in the user's language",
        arguments: [
            ("en", ["OK", "Cancel", "Search", "Back"]),
            ("es", ["Aceptar", "Cancelar", "Buscar", "Atrás"]),
            ("de", ["OK", "Abbrechen", "Suchen", "Zurück"]),
        ]
    )
    func engineDrawnTitlesFollowTheSystemLanguage(_ language: String, _ expected: [String]) {
        let titles = ["OK", "Cancel", "Search", "Back"].map { systemLocalizedTitle($0, localization: language) }
        #expect(titles == expected)
    }
}
