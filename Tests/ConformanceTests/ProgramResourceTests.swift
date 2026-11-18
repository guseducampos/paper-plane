@testable import EngineSwiftUI
import Foundation
import Testing

@Suite(.serialized)
struct ProgramResourceTests {
    @Test("The program bundle is one empty folder for the process, not the host's bundle")
    func theProgramBundleIsOneEmptyFolder() {
        #expect(programResources.directory == emptyResourceBundleDirectory)
        #expect(programResourceBundle.bundleURL.standardizedFileURL.path == emptyResourceBundleDirectory.standardizedFileURL.path)
        #expect(programResourceBundle.bundleURL != Bundle.main.bundleURL)
        #expect(emptyResourceBundleDirectory.lastPathComponent.hasPrefix(emptyResourceBundlePrefix))
    }

    @Test("Deleting the empty bundle's folder while a program runs leaves lookups missing every host resource")
    func deletingTheFolderKeepsLookupsEmpty() throws {
        let resources = try privateEmptyBundle()
        let directory = resources.directory
        defer { try? FileManager.default.removeItem(at: directory) }
        try FileManager.default.removeItem(at: directory)
        let resource = isolatedResource("Search", in: resources)
        #expect(FileManager.default.fileExists(atPath: directory.path), "the folder was not recreated")
        #expect(String(describing: resource.bundle).contains(directory.lastPathComponent))
        #expect(String(localized: resource) == "Search")
        #expect(resources.bundle.localizedString(forKey: "Search", value: nil, table: nil) == "Search")
    }

    @Test("A file left in the empty bundle's folder is cleared before a lookup")
    func aFileLeftInTheFolderIsCleared() throws {
        let resources = try privateEmptyBundle()
        let directory = resources.directory
        defer { try? FileManager.default.removeItem(at: directory) }
        let planted = directory.appending(path: "Localizable.strings")
        try Data("\"Search\" = \"PLANTED\";".utf8).write(to: planted)
        let resource = isolatedResource("Search", in: resources)
        #expect(!FileManager.default.fileExists(atPath: planted.path), "the planted file stayed")
        #expect(String(localized: resource) == "Search")
    }

    @Test("A file left in the empty bundle's folder after earlier lookups is still cleared before the next one")
    func aFileLeftAfterEarlierLookupsIsCleared() throws {
        let resources = try privateEmptyBundle()
        let directory = resources.directory
        defer { try? FileManager.default.removeItem(at: directory) }
        for _ in 0..<3 { _ = isolatedResource("Search", in: resources) }
        let planted = directory.appending(path: "Localizable.strings")
        try Data("\"Search\" = \"PLANTED\";".utf8).write(to: planted)
        let resource = isolatedResource("Search", in: resources)
        #expect(!FileManager.default.fileExists(atPath: planted.path), "the planted file stayed")
        #expect(String(localized: resource) == "Search")
    }

    private func privateEmptyBundle() throws -> ResourcelessBundle {
        let directory = FileManager.default.temporaryDirectory.appending(path: "\(emptyResourceBundlePrefix)test-\(UUID().uuidString).bundle", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return ResourcelessBundle(bundle: try #require(Bundle(url: directory)), directory: directory)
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
