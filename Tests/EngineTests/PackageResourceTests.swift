import Engine
import EngineBytecode
import Foundation
import Testing

private func temporaryModule(_ files: [String: String]) throws -> URL {
    let root = FileManager.default.temporaryDirectory.appending(path: "package-resource-test-\(UUID().uuidString)/Kit", directoryHint: .isDirectory)
    for (path, content) in files {
        let url = root.appending(path: path)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data(content.utf8).write(to: url)
    }
    return root
}

private func colorSet(_ entries: String) -> String {
    "{ \"colors\" : [ \(entries) ], \"info\" : { \"author\" : \"xcode\", \"version\" : 1 } }"
}

private let srgbRed = "{ \"color\" : { \"color-space\" : \"srgb\", \"components\" : { \"alpha\" : \"1.000\", \"blue\" : \"0.000\", \"green\" : \"0.000\", \"red\" : \"1.000\" } }, \"idiom\" : \"universal\" }"

@Suite
struct PackageResourceLoaderTests {
    @Test func colorsReadEveryComponentNotationAndTheDarkAppearance() throws {
        let dark = "{ \"appearances\" : [ { \"appearance\" : \"luminosity\", \"value\" : \"dark\" } ], \"color\" : { \"color-space\" : \"display-p3\", \"components\" : { \"alpha\" : \"0x80\", \"blue\" : \"255\", \"green\" : \"0x33\", \"red\" : \"0.500\" } }, \"idiom\" : \"universal\" }"
        let root = try temporaryModule(["Assets.xcassets/Group/Brand.colorset/Contents.json": colorSet(srgbRed + ", " + dark), "Assets.xcassets/Group/Contents.json": "{}"])
        let loaded = try loadModuleResources(module: "Kit", from: root)
        #expect(loaded.issues.isEmpty, "\(loaded.issues)")
        let color = try #require(loaded.resources.colors["Brand"])
        #expect(color.any == AssetColorComponents(space: .sRGB, red: 1, green: 0, blue: 0, alpha: 1))
        #expect(color.dark == AssetColorComponents(space: .displayP3, red: 0.5, green: Double(0x33) / 255, blue: 1, alpha: Double(0x80) / 255))
    }

    @Test(arguments: [
        ("high contrast", colorSet("{ \"appearances\" : [ { \"appearance\" : \"contrast\", \"value\" : \"high\" } ], \"color\" : { \"color-space\" : \"srgb\", \"components\" : { \"red\" : \"1.000\", \"green\" : \"0.000\", \"blue\" : \"0.000\" } }, \"idiom\" : \"universal\" }")),
        ("gray color space", colorSet("{ \"color\" : { \"color-space\" : \"gray-gamma-22\", \"components\" : { \"white\" : \"0.500\", \"alpha\" : \"1.000\" } }, \"idiom\" : \"universal\" }")),
        ("extended range", colorSet("{ \"color\" : { \"color-space\" : \"srgb\", \"components\" : { \"red\" : \"1.200\", \"green\" : \"0.000\", \"blue\" : \"0.000\" } }, \"idiom\" : \"universal\" }")),
        ("system color", colorSet("{ \"color\" : { \"platform\" : \"ios\", \"reference\" : \"systemBlueColor\" }, \"idiom\" : \"universal\" }")),
        ("device idiom", colorSet(srgbRed.replacingOccurrences(of: "universal", with: "mac"))),
    ])
    func unsupportedColorsAreReported(case name: String, contents: String) throws {
        let root = try temporaryModule(["Assets.xcassets/Brand.colorset/Contents.json": contents])
        let loaded = try loadModuleResources(module: "Kit", from: root)
        #expect(loaded.issues.count == 1, "\(name): \(loaded.issues)")
        #expect(loaded.resources.colors["Brand"] == nil, "\(name)")
    }

    @Test func imagesPickTheirScaleAndTemplateIntent() throws {
        let contents = "{ \"images\" : [ { \"filename\" : \"a.png\", \"idiom\" : \"universal\", \"scale\" : \"1x\" }, { \"filename\" : \"a@3x.png\", \"idiom\" : \"universal\", \"scale\" : \"3x\" }, { \"idiom\" : \"universal\", \"scale\" : \"2x\" } ], \"properties\" : { \"template-rendering-intent\" : \"template\" } }"
        let root = try temporaryModule(["Assets.xcassets/Mark.imageset/Contents.json": contents, "Assets.xcassets/Mark.imageset/a.png": "x", "Assets.xcassets/Mark.imageset/a@3x.png": "x"])
        let loaded = try loadModuleResources(module: "Kit", from: root)
        #expect(loaded.issues.isEmpty, "\(loaded.issues)")
        let image = try #require(loaded.resources.images["Mark"])
        #expect(image.isTemplate)
        #expect(image.variant(forDisplayScale: 1)?.scale == 1)
        #expect(image.variant(forDisplayScale: 2)?.scale == 3)
        #expect(image.variant(forDisplayScale: 4)?.scale == 3)
    }

    @Test(arguments: [
        ("vector", "{ \"images\" : [ { \"filename\" : \"a.pdf\", \"idiom\" : \"universal\" } ] }", "a.pdf"),
        ("preserved vector", "{ \"images\" : [ { \"filename\" : \"a.png\", \"idiom\" : \"universal\" } ], \"properties\" : { \"preserves-vector-representation\" : true } }", "a.png"),
        ("dark image", "{ \"images\" : [ { \"filename\" : \"a.png\", \"idiom\" : \"universal\", \"appearances\" : [ { \"appearance\" : \"luminosity\", \"value\" : \"dark\" } ] } ] }", "a.png"),
        ("missing file", "{ \"images\" : [ { \"filename\" : \"b.png\", \"idiom\" : \"universal\" } ] }", "a.png"),
        ("two at one scale", "{ \"images\" : [ { \"filename\" : \"a.png\", \"idiom\" : \"universal\", \"scale\" : \"1x\" }, { \"filename\" : \"a.png\", \"idiom\" : \"universal\", \"scale\" : \"1x\" } ] }", "a.png"),
    ])
    func unsupportedImagesAreReported(case name: String, contents: String, file: String) throws {
        let root = try temporaryModule(["Assets.xcassets/Mark.imageset/Contents.json": contents, "Assets.xcassets/Mark.imageset/\(file)": "x"])
        let loaded = try loadModuleResources(module: "Kit", from: root)
        #expect(loaded.issues.count == 1, "\(name): \(loaded.issues)")
        #expect(loaded.resources.images["Mark"] == nil, "\(name)")
    }

    @Test func otherAssetKindsNamespacesAndDuplicateNamesAreReported() throws {
        let root = try temporaryModule([
            "Assets.xcassets/Data.dataset/Contents.json": "{}",
            "Assets.xcassets/Spaced/Contents.json": "{ \"properties\" : { \"provides-namespace\" : true } }",
            "Assets.xcassets/Brand.colorset/Contents.json": colorSet(srgbRed),
            "More.xcassets/Brand.colorset/Contents.json": colorSet(srgbRed),
        ])
        let loaded = try loadModuleResources(module: "Kit", from: root)
        #expect(loaded.issues.count == 3, "\(loaded.issues)")
        #expect(loaded.resources.colors["Brand"] != nil)
    }

    @Test func stringsFromCatalogsAndFoldersReachARealBundle() throws {
        let catalog = """
        { "sourceLanguage" : "en", "strings" : {
          "plain" : { "localizations" : { "en" : { "stringUnit" : { "state" : "translated", "value" : "Plain" } }, "pt" : { "stringUnit" : { "state" : "translated", "value" : "Simples" } } } },
          "counted %lld" : { "localizations" : { "en" : { "variations" : { "plural" : { "one" : { "stringUnit" : { "state" : "translated", "value" : "one" } } } } } } }
        }, "version" : "1.0" }
        """
        let root = try temporaryModule([
            "Localizable.xcstrings": catalog,
            "en.lproj/Extra.strings": "\"extra\" = \"Extra\";\n",
        ])
        let loaded = try loadModuleResources(module: "Kit", from: root)
        #expect(loaded.issues.count == 1, "\(loaded.issues)")
        let bundle = try #require(Bundle(url: loaded.resources.bundleDirectory))
        #expect(bundle.localizedString(forKey: "plain", value: nil, table: nil) == "Plain")
        #expect(bundle.localizedString(forKey: "extra", value: nil, table: "Extra") == "Extra")
        #expect(bundle.localizations.contains("pt"))
        #expect(bundle.bundleURL != Bundle.main.bundleURL)
    }
}

@Suite
struct PackageBundleTests {
    @Test func bundleModuleNeedsAModuleWithResources() {
        let kit = SourceFile(name: "Kit/Kit.swift", content: "import SwiftUI\n\npublic let brand = Color(\"Brand\", bundle: .module)\n", module: "Kit")
        let entry = SourceFile(name: "main.swift", content: "import Kit\nprint(1)\n")
        guard case .rejected(let diagnostics) = compileProgram(files: [kit, entry]) else {
            Issue.record("Bundle.module compiled in a module without resources")
            return
        }
        #expect(diagnostics.contains { $0.code == .unsupportedMember && $0.file == "Kit/Kit.swift" && $0.line == 3 })
    }
}
