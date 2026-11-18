import AppKit
import Foundation
import ImageIO
import Testing
import UniformTypeIdentifiers


let hostResourceProgram = #"""
import SwiftUI

struct ContentView: View {
    @State private var isOn = true
    @State private var name = ""
    @State private var amount = 2
    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 4) {
                Text("greeting")
                Text("count \(3)")
                Text("**bold** greeting")
                Text("label \(Text("greeting"))")
                Text("greeting", tableName: "Localizable")
                Button("greeting") {}
                Label("greeting", image: "logo")
                Label("greeting", systemImage: "star")
                Toggle("greeting", isOn: $isOn)
                TextField("greeting", text: $name)
                Stepper("greeting", value: $amount)
                Image("logo")
                Color("brand").frame(width: 40, height: 10)
                HStack(spacing: 0) {
                    Text("greeting").fixedSize()
                    GeometryReader { proxy in
                        Color.clear.onAppear { print("rest of the row", proxy.size.width) }
                    }
                }
                .frame(width: 300, height: 20)
                ScrollView {
                    LazyVStack(alignment: .leading) {
                        ForEach(0..<30, id: \.self) { row in
                            Text("greeting").onAppear { print("row", row) }
                        }
                    }
                }
                .frame(height: 100)
            }
            .frame(width: 320)
            .navigationTitle("greeting")
        }
    }
}
"""#

let hostResourceControlsProgram = #"""
import Charts
import SwiftUI

struct Sale: Identifiable {
    let id: Int
    let amount: Double
}

struct ContentView: View {
    @State private var choice = 0
    @State private var number = 4
    @State private var showsAlert = true
    let sales = [Sale(id: 0, amount: 3), Sale(id: 1, amount: 5)]
    var body: some View {
        TabView {
            Tab("greeting", systemImage: "star") {
                Form {
                    Section("greeting") {
                        LabeledContent("greeting", value: "value")
                        DisclosureGroup("greeting") { Text("inside") }
                        ProgressView("greeting", value: 0.5)
                        Menu("greeting") { Button("greeting") {} }
                        Picker("greeting", selection: $choice) {
                            Text("greeting").tag(0)
                            Text("other").tag(1)
                        }
                        TextField("greeting", value: $number, format: .number)
                        GroupBox("greeting") { Text("boxed") }
                        Text("row").badge("greeting")
                    }
                    Chart(sales) { sale in
                        BarMark(x: .value("greeting", sale.id), y: .value("greeting", sale.amount))
                    }
                    .chartXAxisLabel("greeting")
                    .chartYAxisLabel("greeting")
                    .frame(height: 120)
                }
                .alert("greeting", isPresented: $showsAlert) {}
            }
            Tab("greeting", systemImage: "circle") {
                Text("second")
            }
        }
        .frame(width: 420, height: 560)
    }
}
"""#

let hostTranslations: [String: String] = [
    "greeting": "A much longer translation that the host app ships for this key and wraps",
    "count %lld": "HOST COUNT %lld IS LONGER",
    "**bold** greeting": "HOST BOLD TRANSLATION",
    "%@": "HOST %@ HOST",
    "label %@": "HOST LABEL %@ HOST",
    "OK": "HOST OK BUTTON",
    "Back": "HOST BACK BUTTON",
]

struct HostResourceBundle {
    let root: URL
    let app: URL

    var executable: URL { app.appending(path: "Contents/MacOS/dui") }
    var resources: URL { app.appending(path: "Contents/Resources") }

    static func make(platform: String = "macosx") async throws -> HostResourceBundle {
        let root = FileManager.default.temporaryDirectory.appending(path: "dui-host-resources-\(UUID().uuidString)")
        let app = root.appending(path: "Host.app")
        let bundle = HostResourceBundle(root: root, app: app)
        try FileManager.default.createDirectory(at: bundle.resources.appending(path: "en.lproj"), withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: bundle.executable.deletingLastPathComponent(), withIntermediateDirectories: true)
        try FileManager.default.copyItem(at: duiExecutable, to: bundle.executable)
        try bundle.writeInfo()
        try bundle.writeStrings()
        let logo = try redSquarePNG()
        try logo.write(to: bundle.resources.appending(path: "logo.png"))
        try await bundle.compileAssets(logo: logo, platform: platform)
        return bundle
    }

    func remove() {
        try? FileManager.default.removeItem(at: root)
    }

    private func writeInfo() throws {
        let info: [String: Any] = [
            "CFBundleExecutable": "dui",
            "CFBundleIdentifier": "dynamicui.tests.host-resources",
            "CFBundlePackageType": "APPL",
            "CFBundleDevelopmentRegion": "en",
            "CFBundleName": "Host",
        ]
        let data = try PropertyListSerialization.data(fromPropertyList: info, format: .xml, options: 0)
        try data.write(to: app.appending(path: "Contents/Info.plist"))
    }

    private func writeStrings() throws {
        let lines = hostTranslations.keys.sorted().map { key in
            "\"\(escaped(key))\" = \"\(escaped(hostTranslations[key] ?? ""))\";"
        }
        let text = lines.joined(separator: "\n") + "\n"
        try text.write(to: resources.appending(path: "en.lproj/Localizable.strings"), atomically: true, encoding: .utf8)
        try text.write(to: resources.appending(path: "Localizable.strings"), atomically: true, encoding: .utf8)
    }

    private func escaped(_ text: String) -> String {
        text.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: "\"", with: "\\\"")
    }

    private func compileAssets(logo: Data, platform: String) async throws {
        let catalog = root.appending(path: "Assets.xcassets")
        let color = catalog.appending(path: "brand.colorset")
        let image = catalog.appending(path: "logo.imageset")
        try FileManager.default.createDirectory(at: color, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: image, withIntermediateDirectories: true)
        try #"{"info":{"author":"xcode","version":1}}"#.write(to: catalog.appending(path: "Contents.json"), atomically: true, encoding: .utf8)
        let colorContents = #"{"colors":[{"color":{"color-space":"srgb","components":{"alpha":"1.000","blue":"0.000","green":"0.000","red":"1.000"}},"idiom":"universal"}],"info":{"author":"xcode","version":1}}"#
        try colorContents.write(to: color.appending(path: "Contents.json"), atomically: true, encoding: .utf8)
        try logo.write(to: image.appending(path: "logo.png"))
        let imageContents = #"{"images":[{"filename":"logo.png","idiom":"universal","scale":"1x"}],"info":{"author":"xcode","version":1}}"#
        try imageContents.write(to: image.appending(path: "Contents.json"), atomically: true, encoding: .utf8)
        let output = try await ProcessRunner.run(
            executable: URL(fileURLWithPath: "/usr/bin/xcrun"),
            arguments: [
                "actool", catalog.path, "--compile", resources.path, "--platform", platform,
                "--minimum-deployment-target", "26.0", "--output-partial-info-plist", root.appending(path: "assets.plist").path,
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

func redSquarePNG() throws -> Data {
    let side = 24
    guard let context = CGContext(
        data: nil, width: side, height: side, bitsPerComponent: 8, bytesPerRow: 0,
        space: CGColorSpace(name: CGColorSpace.sRGB) ?? CGColorSpaceCreateDeviceRGB(),
        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
    ) else { throw HostResourceFailure(message: "no bitmap context") }
    context.setFillColor(red: 1, green: 0, blue: 0, alpha: 1)
    context.fill(CGRect(x: 0, y: 0, width: side, height: side))
    guard let image = context.makeImage() else { throw HostResourceFailure(message: "no image") }
    let data = NSMutableData()
    guard let destination = CGImageDestinationCreateWithData(data, UTType.png.identifier as CFString, 1, nil) else {
        throw HostResourceFailure(message: "no PNG destination")
    }
    CGImageDestinationAddImage(destination, image, nil)
    guard CGImageDestinationFinalize(destination) else { throw HostResourceFailure(message: "PNG not written") }
    return data as Data
}

private func render(_ program: URL, with executable: URL, into directory: URL, name: String) async throws -> (output: Data, image: Data) {
    let image = directory.appending(path: "\(name).png")
    let output = try await ProcessRunner.run(executable: executable, arguments: ["render", program.path, image.path, "--live"], timeout: 120)
    guard output.exit == .exited(0) else {
        throw HostResourceFailure(message: "\(name) render ended with \(output.exit): \(output.stderrText)")
    }
    return (output.stdout, try Data(contentsOf: image))
}

func sortedLines(_ output: Data) -> [String] {
    String(decoding: output, as: UTF8.self).split(separator: "\n").map(String.init).sorted()
}

@Suite(.serialized)
struct HostResourceTests {
    @Test("The host bundle used by the test really holds the names the program uses")
    func theHostBundleResolvesItsNames() async throws {
        let host = try await HostResourceBundle.make()
        defer { host.remove() }
        let bundle = try #require(Bundle(url: host.app))
        #expect(bundle.localizedString(forKey: "greeting", value: nil, table: nil) == hostTranslations["greeting"])
        #expect(NSColor(named: "brand", bundle: bundle) != nil)
        #expect(bundle.image(forResource: "logo") != nil)
    }

    @Test(
        "A program draws, lays out and appears exactly the same whether or not the host has its names",
        arguments: [hostResourceProgram, hostResourceControlsProgram]
    )
    func hostResourcesDoNotReachTheProgram(source: String) async throws {
        let host = try await HostResourceBundle.make()
        defer { host.remove() }
        let program = host.root.appending(path: "program.swift")
        try source.write(to: program, atomically: true, encoding: .utf8)
        let bare = try await render(program, with: duiExecutable, into: host.root, name: "bare")
        let hosted = try await render(program, with: host.executable, into: host.root, name: "hosted")
        #expect(
            sortedLines(hosted.output) == sortedLines(bare.output),
            "output differs:\nbare\n\(String(decoding: bare.output, as: UTF8.self))\nhosted\n\(String(decoding: hosted.output, as: UTF8.self))"
        )
        let saved = host.root.deletingLastPathComponent().appending(path: "dui-host-resources-mismatch")
        if hosted.image != bare.image {
            try? FileManager.default.createDirectory(at: saved, withIntermediateDirectories: true)
            try? bare.image.write(to: saved.appending(path: "bare.png"))
            try? hosted.image.write(to: saved.appending(path: "hosted.png"))
        }
        #expect(hosted.image == bare.image, "images differ, saved in \(saved.path)")
    }
}
