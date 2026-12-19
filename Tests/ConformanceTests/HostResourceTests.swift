import AppKit
import Foundation
import Testing

let hostResourceFixtures = ConformanceLayout.repositoryRoot.appending(path: "Scripts/host-resources")
let hostResourcePrograms = ["names.swift", "controls.swift", "search.swift", "errors.swift"]

struct HostResourceBundle {
    let root: URL
    let app: URL

    var executable: URL { app.appending(path: "Contents/MacOS/paperplane") }
    var resources: URL { app.appending(path: "Contents/Resources") }

    static func makeWithOnlyALocalization(_ language: String) throws -> HostResourceBundle {
        let root = FileManager.default.temporaryDirectory.appending(path: "paperplane-host-language-\(UUID().uuidString)")
        let bundle = HostResourceBundle(root: root, app: root.appending(path: "Host.app"))
        let manager = FileManager.default
        try manager.createDirectory(at: bundle.resources.appending(path: "\(language).lproj"), withIntermediateDirectories: true)
        try manager.createDirectory(at: bundle.executable.deletingLastPathComponent(), withIntermediateDirectories: true)
        try manager.copyItem(at: paperplaneExecutable, to: bundle.executable)
        try bundle.writeInfo(developmentRegion: language)
        try Data("\"greeting\" = \"Hallo\";\n".utf8).write(to: bundle.resources.appending(path: "\(language).lproj/Localizable.strings"))
        return bundle
    }

    static func make() async throws -> HostResourceBundle {
        let root = FileManager.default.temporaryDirectory.appending(path: "paperplane-host-resources-\(UUID().uuidString)")
        let bundle = HostResourceBundle(root: root, app: root.appending(path: "Host.app"))
        let manager = FileManager.default
        try manager.createDirectory(at: bundle.resources.appending(path: "en.lproj"), withIntermediateDirectories: true)
        try manager.createDirectory(at: bundle.executable.deletingLastPathComponent(), withIntermediateDirectories: true)
        try manager.copyItem(at: paperplaneExecutable, to: bundle.executable)
        try bundle.writeInfo()
        let strings = hostResourceFixtures.appending(path: "Localizable.strings")
        try manager.copyItem(at: strings, to: bundle.resources.appending(path: "en.lproj/Localizable.strings"))
        try manager.copyItem(at: strings, to: bundle.resources.appending(path: "Localizable.strings"))
        try manager.copyItem(at: hostResourceFixtures.appending(path: "logo.png"), to: bundle.resources.appending(path: "logo.png"))
        try await bundle.compileAssets()
        return bundle
    }

    func remove() {
        try? FileManager.default.removeItem(at: root)
    }

    private func writeInfo(developmentRegion: String = "en") throws {
        let info: [String: Any] = [
            "CFBundleExecutable": "paperplane",
            "CFBundleIdentifier": "paperplane.tests.host-resources",
            "CFBundlePackageType": "APPL",
            "CFBundleDevelopmentRegion": developmentRegion,
            "CFBundleName": "Host",
        ]
        let data = try PropertyListSerialization.data(fromPropertyList: info, format: .xml, options: 0)
        try data.write(to: app.appending(path: "Contents/Info.plist"))
    }

    private func compileAssets() async throws {
        let output = try await ProcessRunner.run(
            executable: URL(fileURLWithPath: "/usr/bin/xcrun"),
            arguments: [
                "actool", hostResourceFixtures.appending(path: "Assets.xcassets").path, "--compile", resources.path,
                "--platform", "macosx", "--minimum-deployment-target", "26.0",
                "--output-partial-info-plist", root.appending(path: "assets.plist").path,
            ],
            timeout: 120
        )
        guard output.exit == .exited(0), FileManager.default.fileExists(atPath: resources.appending(path: "Assets.car").path) else {
            throw HostResourceFailure(message: "actool failed: \(output.exit) \(output.stderrText)")
        }
    }
}

struct HostResourceFailure: Error, CustomStringConvertible {
    let message: String
    var description: String { message }
}

func sortedLines(_ output: Data) -> [String] {
    String(decoding: output, as: UTF8.self).split(separator: "\n").map(String.init).sorted()
}

private func render(_ program: URL, with executable: URL, into directory: URL, name: String) async throws -> (output: Data, image: Data) {
    let image = directory.appending(path: "\(name).png")
    let output = try await ProcessRunner.run(executable: executable, arguments: ["render", program.path, image.path, "--live"], timeout: 120)
    guard output.exit == .exited(0) else {
        throw HostResourceFailure(message: "\(name) render ended with \(output.exit): \(output.stderrText)")
    }
    return (output.stdout, try Data(contentsOf: image))
}

@Suite(.serialized)
struct HostResourceTests {
    @Test("The host bundle used by the test really holds the names the programs use")
    func theHostBundleResolvesItsNames() async throws {
        let host = try await HostResourceBundle.make()
        defer { host.remove() }
        let bundle = try #require(Bundle(url: host.app))
        #expect(bundle.localizedString(forKey: "greeting", value: nil, table: nil) != "greeting")
        #expect(bundle.localizedString(forKey: "%@", value: nil, table: nil) != "%@")
        #expect(NSColor(named: "brand", bundle: bundle) != nil)
        #expect(bundle.image(forResource: "logo") != nil)
    }

    @Test(
        "A program draws, lays out and appears exactly the same whether or not the host has its names",
        arguments: hostResourcePrograms
    )
    func hostResourcesDoNotReachTheProgram(name: String) async throws {
        let host = try await HostResourceBundle.make()
        defer { host.remove() }
        let program = hostResourceFixtures.appending(path: name)
        let bare = try await render(program, with: paperplaneExecutable, into: host.root, name: "bare")
        let hosted = try await render(program, with: host.executable, into: host.root, name: "hosted")
        #expect(
            sortedLines(hosted.output) == sortedLines(bare.output),
            "output differs:\nbare\n\(String(decoding: bare.output, as: UTF8.self))\nhosted\n\(String(decoding: hosted.output, as: UTF8.self))"
        )
        let saved = host.root.deletingLastPathComponent().appending(path: "paperplane-host-resources-mismatch-\(name)")
        if hosted.image != bare.image {
            try? FileManager.default.createDirectory(at: saved, withIntermediateDirectories: true)
            try? bare.image.write(to: saved.appending(path: "bare.png"))
            try? hosted.image.write(to: saved.appending(path: "hosted.png"))
        }
        #expect(hosted.image == bare.image, "images differ, saved in \(saved.path)")
    }

    @Test("Foundation's error text a program prints does not follow the only localization the host app ships")
    func errorTextIgnoresTheHostsLocalizations() async throws {
        let host = try HostResourceBundle.makeWithOnlyALocalization("de")
        defer { host.remove() }
        let program = hostResourceFixtures.appending(path: "errors.swift")
        let bare = try await render(program, with: paperplaneExecutable, into: host.root, name: "bare")
        let hosted = try await render(program, with: host.executable, into: host.root, name: "hosted")
        #expect(
            hosted.output == bare.output,
            "output differs:\nbare\n\(String(decoding: bare.output, as: UTF8.self))\nhosted\n\(String(decoding: hosted.output, as: UTF8.self))"
        )
        #expect(hosted.image == bare.image)
    }
}
