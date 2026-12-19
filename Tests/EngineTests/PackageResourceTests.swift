import CoreGraphics
import Engine
import EngineBytecode
import Foundation
import ImageIO
import Testing
import UniformTypeIdentifiers

private func pngData(width: Int, height: Int) throws -> Data {
    let context = try #require(CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
    let image = try #require(context.makeImage())
    let data = NSMutableData()
    let destination = try #require(CGImageDestinationCreateWithData(data, UTType.png.identifier as CFString, 1, nil))
    CGImageDestinationAddImage(destination, image, nil)
    #expect(CGImageDestinationFinalize(destination))
    return data as Data
}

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
        let root = try temporaryModule(["Assets.xcassets/Mark.imageset/Contents.json": contents])
        try pngData(width: 2, height: 2).write(to: root.appending(path: "Assets.xcassets/Mark.imageset/a.png"))
        try pngData(width: 6, height: 6).write(to: root.appending(path: "Assets.xcassets/Mark.imageset/a@3x.png"))
        let loaded = try loadModuleResources(module: "Kit", from: root)
        #expect(loaded.issues.isEmpty, "\(loaded.issues)")
        let image = try #require(loaded.resources.images["Mark"])
        #expect(image.renderingIntent == .template)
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
struct PackageResourceEdgeTests {
    @Test func looseImagesAndLooseStringsAreReported() throws {
        let root = try temporaryModule(["Resources/Loose.png": "x", "Resources/Root.strings": "\"a\" = \"b\";\n"])
        #expect(moduleHasResources(root))
        let loaded = try loadModuleResources(module: "Kit", from: root)
        #expect(loaded.issues.count == 2, "\(loaded.issues)")
    }

    @Test func imageFilesTheBridgeCannotDrawAreReportedWhenLoading() throws {
        let contents = "{ \"images\" : [ { \"filename\" : \"a.png\", \"idiom\" : \"universal\" } ] }"
        let oversized = try temporaryModule(["Assets.xcassets/Mark.imageset/Contents.json": contents])
        try pngData(width: 4097, height: 1).write(to: oversized.appending(path: "Assets.xcassets/Mark.imageset/a.png"))
        #expect(try loadModuleResources(module: "Kit", from: oversized).issues.count == 1)
        let corrupt = try temporaryModule(["Assets.xcassets/Mark.imageset/Contents.json": contents, "Assets.xcassets/Mark.imageset/a.png": "not a png"])
        #expect(try loadModuleResources(module: "Kit", from: corrupt).issues.count == 1)
        let truncated = try temporaryModule(["Assets.xcassets/Mark.imageset/Contents.json": contents])
        try pngData(width: 64, height: 64).prefix(40).write(to: truncated.appending(path: "Assets.xcassets/Mark.imageset/a.png"))
        #expect(try loadModuleResources(module: "Kit", from: truncated).issues.count == 1)
        let fine = try temporaryModule(["Assets.xcassets/Mark.imageset/Contents.json": contents])
        try pngData(width: 4, height: 2).write(to: fine.appending(path: "Assets.xcassets/Mark.imageset/a.png"))
        #expect(try loadModuleResources(module: "Kit", from: fine).issues.isEmpty)
    }

    @Test func anExplicitOriginalIntentIsKeptApartFromTheDefault() throws {
        let original = "{ \"images\" : [ { \"filename\" : \"a.png\", \"idiom\" : \"universal\" } ], \"properties\" : { \"template-rendering-intent\" : \"original\" } }"
        let plain = "{ \"images\" : [ { \"filename\" : \"a.png\", \"idiom\" : \"universal\" } ] }"
        let root = try temporaryModule(["Assets.xcassets/Kept.imageset/Contents.json": original, "Assets.xcassets/Plain.imageset/Contents.json": plain])
        try pngData(width: 2, height: 2).write(to: root.appending(path: "Assets.xcassets/Kept.imageset/a.png"))
        try pngData(width: 2, height: 2).write(to: root.appending(path: "Assets.xcassets/Plain.imageset/a.png"))
        let loaded = try loadModuleResources(module: "Kit", from: root)
        #expect(loaded.resources.images["Kept"]?.renderingIntent == .original)
        #expect(loaded.resources.images["Plain"]?.renderingIntent == .default)
    }

    @Test func aFolderWithoutAssetsHasNoResources() throws {
        let root = try temporaryModule(["README.md": "kit", ".DS_Store": "x", "Kit.swift": "public let a = 1\n"])
        #expect(!moduleHasResources(root))
    }

    @Test func theStringBundleTakesTheCatalogsSourceLanguage() throws {
        let catalog = "{ \"sourceLanguage\" : \"fr\", \"strings\" : { \"hello\" : { \"localizations\" : { \"fr\" : { \"stringUnit\" : { \"state\" : \"translated\", \"value\" : \"Bonjour\" } } } } }, \"version\" : \"1.0\" }"
        let root = try temporaryModule(["Localizable.xcstrings": catalog])
        let loaded = try loadModuleResources(module: "Kit", from: root)
        let bundle = try #require(Bundle(url: loaded.resources.bundleDirectory))
        #expect(bundle.developmentLocalization == "fr")
    }
}

@Suite
struct PackageResourceHostileTests {
    @Test func localizationNamesCannotWriteOutsideTheCache() throws {
        let catalog = "{ \"sourceLanguage\" : \"en\", \"strings\" : { \"k\" : { \"localizations\" : { \"../../../../escaped\" : { \"stringUnit\" : { \"state\" : \"translated\", \"value\" : \"x\" } } } } }, \"version\" : \"1.0\" }"
        let root = try temporaryModule(["Localizable.xcstrings": catalog])
        let cache = root.deletingLastPathComponent().appending(path: "deep/cache/root", directoryHint: .isDirectory)
        let loaded = try loadModuleResources(module: "Kit", from: root, cacheRoot: cache)
        #expect(loaded.issues.count == 1, "\(loaded.issues)")
        let escaped = root.deletingLastPathComponent().appending(path: "escaped.lproj")
        #expect(!FileManager.default.fileExists(atPath: escaped.path))
        #expect(throws: PackageResourceIssue.self) { try loadModuleResources(module: "../Kit", from: root, cacheRoot: cache) }
    }

    @Test func concurrentLoadsAllReturnAReadableBundle() async throws {
        let root = try temporaryModule(["en.lproj/Localizable.strings": "\"k\" = \"value\";\n"])
        let cache = root.deletingLastPathComponent().appending(path: "cache", directoryHint: .isDirectory)
        let readable = try await withThrowingTaskGroup(of: Bool.self) { group in
            for _ in 0..<8 {
                group.addTask {
                    let loaded = try loadModuleResources(module: "Kit", from: root, cacheRoot: cache)
                    return Bundle(url: loaded.resources.bundleDirectory)?.localizedString(forKey: "k", value: nil, table: nil) == "value"
                }
            }
            return try await group.reduce(into: [Bool]()) { $0.append($1) }
        }
        #expect(readable.allSatisfy { $0 }, "\(readable)")
    }

    @Test func anUnfinishedBundleIsWrittenAgain() throws {
        let root = try temporaryModule(["en.lproj/Localizable.strings": "\"k\" = \"value\";\n"])
        let cache = root.deletingLastPathComponent().appending(path: "cache", directoryHint: .isDirectory)
        let first = try loadModuleResources(module: "Kit", from: root, cacheRoot: cache).resources.bundleDirectory
        try FileManager.default.removeItem(at: first.appending(path: "Contents/Resources"))
        try FileManager.default.removeItem(at: first.appending(path: "Contents/PaperPlane-complete"))
        let second = try loadModuleResources(module: "Kit", from: root, cacheRoot: cache).resources.bundleDirectory
        #expect(Bundle(url: second)?.localizedString(forKey: "k", value: nil, table: nil) == "value")
        #expect(second == first)
        _ = try loadModuleResources(module: "Kit", from: root, cacheRoot: cache)
        let leftovers = try FileManager.default.contentsOfDirectory(atPath: cache.path).filter { $0.hasPrefix(".") }
        #expect(leftovers.isEmpty, "\(leftovers)")
    }

    @Test func colorEntriesWithUnknownKeysOrRepeatedAppearancesAreReported() throws {
        let repeated = try temporaryModule(["Assets.xcassets/Brand.colorset/Contents.json": colorSet(srgbRed + ", " + srgbRed)])
        #expect(try loadModuleResources(module: "Kit", from: repeated).issues.count == 1)
        let sized = srgbRed.replacingOccurrences(of: "\"idiom\" : \"universal\"", with: "\"idiom\" : \"universal\", \"subtype\" : \"retina4\"")
        let unknown = try temporaryModule(["Assets.xcassets/Brand.colorset/Contents.json": colorSet(sized)])
        #expect(try loadModuleResources(module: "Kit", from: unknown).issues.count == 1)
    }
}

@Suite
struct PackageBundleTests {
    @Test func bundleModuleCannotBeAGenericViewsPublicDefaultValue() throws {
        let resources = ModuleResources(module: "Kit", bundleDirectory: FileManager.default.temporaryDirectory, colors: [:], images: [:])
        let kit = SourceFile(name: "Kit/Kit.swift", content: """
        import SwiftUI

        public struct KitCard<Content: View>: View {
            let title: Text
            let content: () -> Content

            public init(title: Text = Text("kit.title", bundle: .module), @ViewBuilder content: @escaping () -> Content) {
                self.title = title
                self.content = content
            }

            public var body: some View {
                VStack {
                    title
                    content()
                }
            }
        }
        """, module: "Kit")
        let entry = SourceFile(name: "main.swift", content: "import SwiftUI\nimport Kit\n\nstruct ContentView: View {\n    var body: some View {\n        KitCard { Text(\"a\") }\n    }\n}\n")
        guard case .rejected(let diagnostics) = compileProgram(files: [kit, entry], resources: PackageResourceSet([resources])) else {
            Issue.record("Bundle.module compiled in a generic view's public default value")
            return
        }
        #expect(diagnostics.contains { $0.file == "Kit/Kit.swift" && $0.line == 7 }, "\(diagnostics)")
    }

    @Test func bundleModuleCannotBeAPublicDefaultValue() throws {
        let resources = ModuleResources(module: "Kit", bundleDirectory: FileManager.default.temporaryDirectory, colors: [:], images: [:])
        let kit = SourceFile(name: "Kit/Kit.swift", content: """
        import SwiftUI

        public struct KitTitle: View {
            let title: Text

            public init(title: Text = Text("kit.title", bundle: .module)) {
                self.title = title
            }

            public var body: some View {
                title
            }
        }
        """, module: "Kit")
        let entry = SourceFile(name: "main.swift", content: "import SwiftUI\nimport Kit\n\nstruct ContentView: View {\n    var body: some View {\n        KitTitle()\n    }\n}\n")
        guard case .rejected(let diagnostics) = compileProgram(files: [kit, entry], resources: PackageResourceSet([resources])) else {
            Issue.record("Bundle.module compiled in a public default value")
            return
        }
        #expect(diagnostics.contains { $0.file == "Kit/Kit.swift" && $0.line == 6 }, "\(diagnostics)")
    }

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
