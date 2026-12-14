import BindingGenerator
import Foundation
import Testing

private let repositoryRoot = URL(fileURLWithPath: #filePath)
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .deletingLastPathComponent()

private func entries(_ interface: String) -> [APIEntry] {
    var reader = InterfaceReader()
    reader.read([interface])
    return reader.entries
}

private func sdkPath(_ platform: InterfacePlatform = .macOS) -> String? {
    let process = Process()
    let pipe = Pipe()
    process.executableURL = URL(fileURLWithPath: "/usr/bin/xcrun")
    process.arguments = ["--sdk", sdkNames[platform] ?? "macosx", "--show-sdk-path"]
    process.standardOutput = pipe
    guard (try? process.run()) != nil else { return nil }
    let data = pipe.fileHandleForReading.readDataToEndOfFile()
    process.waitUntilExit()
    return String(decoding: data, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)
}

private func interfaces(_ platform: InterfacePlatform) throws -> [String] {
    let sdk = try #require(sdkPath(platform))
    return frameworkInterfaces(sdk: sdk, platform: platform).compactMap { try? String(contentsOfFile: $0, encoding: .utf8) }
}

private func model(_ interface: String) -> BindingModel {
    var macOS = InterfaceReader(platform: .macOS)
    macOS.read([interface])
    var iOS = InterfaceReader(platform: .iOS)
    iOS.read([interface])
    return BindingModel(macOS: macOS, iOS: iOS)
}

@Test func generatedFilesMatchTheGeneratorForBothSDKs() throws {
    let output = try #require(bindingOutputs(macOSInterfaces: try interfaces(.macOS), iOSInterfaces: try interfaces(.iOS)))
    for file in output.files {
        let onDisk = try String(contentsOf: repositoryRoot.appending(path: file.path), encoding: .utf8)
        #expect(onDisk == file.text, "\(file.path) is stale, so run swift run bindgen")
    }
}

@Test func moduleSelectorsAreRemoved() {
    let found = entries("""
    public struct Label : SwiftUICore::View {
      public init(_ title: Swift::String)
    }
    """)
    #expect(found.count == 1)
    #expect(found.first?.parameters.first?.kind == .string)
}

@Test func onlyTheFirstConditionalClauseIsRead() {
    let found = entries("""
    #if compiler(>=5.3) && $Feature
    public struct Label : View {
      public init(_ title: String)
    }
    #else
    public struct Label : View {
      public init(_ title: String, extra: Int)
    }
    #endif
    """)
    #expect(found.map(\.parameters.count) == [1])
}

@Test(arguments: [
    "@available(macOS, unavailable)",
    "@available(anyAppleOS, unavailable)",
    "@available(anyAppleOS, deprecated: 27.0, message: \"m\")",
    "@available(anyAppleOS, deprecated, message: \"m\")",
    "@available(*, deprecated)",
    "@available(macOS, introduced: 10.15, deprecated: 12.0)",
    "@available(macOS, deprecated, introduced: 10.15)",
    "@_spi(Private)",
])
func unavailableDeclarationsAreSkipped(attribute: String) {
    let found = entries("""
    public struct Label : View {
      \(attribute) public init(_ title: String)
    }
    """)
    #expect(found.isEmpty)
}

@Test(arguments: [
    "@available(macOS 10.15, iOS 13.0, *)",
    "@available(macOS 15.4, iOS 18.4, *)",
    "@available(macOS 26.0, *)",
    "@available(macOS, introduced: 26.0)",
    "@available(macOS 27.0, *)",
    "@available(anyAppleOS 27.1, *)",
    "@available(anyAppleOS, introduced: 27.0, deprecated: 100000.0)",
    "@available(macOS, introduced: 11.0, deprecated: 100000.0)",
])
func availableDeclarationsAreKept(attribute: String) {
    let found = entries("""
    public struct Label : View {
      \(attribute) public init(_ title: String)
    }
    """)
    #expect(found.count == 1)
}

@Test func anUnsupportedOverloadIsKeptBesideACallableOne() {
    let found = entries("""
    extension View {
      public func tint(_ amount: Double) -> some View
      public func tint<S>(_ style: S) -> some View where S : Hashable
      public func hidden(_ style: Style) -> some View
    }
    """)
    #expect(found.count == 2)
    #expect(found.filter(\.isCallable).count == 1)
    #expect(found.contains { $0.parameters.first?.kind == .unsupportedGeneric })
}

@Test func anUnsupportedPositionalDefaultStaysInTheGeneratedCall() {
    var reader = InterfaceReader()
    reader.read(["""
    extension View {
      public func inset(_ edges: Edge.Set = .all, _ length: CGFloat? = nil) -> some View
    }
    """])
    let bridge = writeBridge(reader.entries)
    #expect(bridge.contains(".inset(.all, node.cgFloat(2))"))
}

@Test func theOutputDoesNotDependOnDeclarationOrder() {
    let forward = """
    extension View {
      public func first(_ value: Double) -> some View
      public func second() -> some View
    }
    """
    let backward = """
    extension View {
      public func second() -> some View
      public func first(_ value: Double) -> some View
    }
    """
    #expect(writeBridge(entries(forward)) == writeBridge(entries(backward)))
    #expect(writeAPITable(entries(forward), concreteMethods: [:]) == writeAPITable(entries(backward), concreteMethods: [:]))
}

@Test func underscoredLabelsAndUnsafeViewsAreLeftOut() {
    let found = entries("""
    public struct Label : View {
      public init(_internal: String)
    }
    public struct SettingsLink : View {
      public init()
    }
    """)
    #expect(found.isEmpty)
}

@Test func apisThatCrashTheHostAreLeftOut() {
    let found = entries("""
    extension View {
      public func gridCellColumns(_ count: Int) -> some View
    }
    public struct Slider<Label> : View where Label : View {
      public init<V>(value: Binding<V>, in bounds: ClosedRange<V> = 0...1, enabledBounds: ClosedRange<V>? = nil, @ViewBuilder label: () -> Label) where V : BinaryFloatingPoint, V.Stride : BinaryFloatingPoint
    }
    """)
    #expect(found.isEmpty)
}

@Test func methodsReturningAnotherKindOfThingAreNotConcreteMethods() {
    var reader = InterfaceReader()
    reader.read(["""
    public struct Paint : Scenery, View {
      public init()
    }
    extension Scenery {
      public func hidden() -> some Scenery
    }
    """])
    #expect(reader.concreteMethods.isEmpty)
}

@Test func aBuilderOfAnUnbridgedKindCanBlockAMatch() {
    let found = entries("""
    extension View {
      public func bar<C>(@ViewBuilder content: () -> C) -> some View where C : View
      public func bar<C>(@ToolbarBuilder content: () -> C) -> some View where C : ToolbarContent
    }
    """)
    #expect(found.contains { $0.parameters.first?.kind == .unsupportedBuilder })
}

@Test func aSameTypeExtensionIsCallableOnlyWhenItFixesItsGenericsToKnownTypes() {
    let found = entries("""
    public struct Tile<Content> : View where Content : View {
      public init(@ViewBuilder content: () -> Content)
    }
    extension Tile where Content == Text {
      public init(_ title: String)
    }
    extension Tile where Content == EmptyView {
      public init(empty: String)
    }
    extension Tile where Content == TileConfiguration.Label {
      public init(configured: String)
    }
    public struct Badge<Title, Icon> : View where Title : View, Icon : View {
      public init(@ViewBuilder title: () -> Title, @ViewBuilder icon: () -> Icon)
    }
    extension Badge where Title == Text, Icon == Image {
      public init(_ title: String, systemImage: String)
    }
    public struct Picked<Selection, Content> : View where Selection : Hashable, Content : View {
    }
    extension Picked where Selection == Never {
      public init(@ViewBuilder content: () -> Content)
    }
    extension Picked where Selection == Int {
      public init(numbered: String, @ViewBuilder content: () -> Content)
    }
    """)
    let callable = found.filter(\.isCallable).map { "\($0.owner).\($0.name)(\($0.parameters.map { $0.label ?? "_" }.joined(separator: ",")))" }
    #expect(callable.sorted() == [
        "Badge.init(_,systemImage)", "Badge.init(title,icon)", "Picked.init(content)",
        "Tile.init(_)", "Tile.init(content)", "Tile.init(empty)",
    ])
    #expect(found.contains { $0.parameters.first?.label == "configured" && !$0.isCallable })
    #expect(found.contains { $0.parameters.first?.label == "numbered" && !$0.isCallable })
}

@Test func aConditionalViewConformanceConstrainsTheBuilders() {
    let found = entries("""
    public struct Group<Header, Content> {
    }
    extension Group : View where Header : View, Content : View {
    }
    extension Group {
      public init(@ViewBuilder content: () -> Content, @ViewBuilder header: () -> Header)
    }
    """)
    #expect(found.first?.parameters.map(\.kind) == [.viewBuilder, .viewBuilder])
    #expect(found.first?.isCallable == true)
}

@Test func aBinaryFloatingPointGenericIsADouble() {
    let found = entries("""
    public struct Meter : View {
      public init<V>(value: V?, total: V = 1.0) where V : BinaryFloatingPoint
      public init<V>(count: V) where V : BinaryInteger
    }
    """)
    #expect(found.first { $0.parameters.first?.label == "value" }?.parameters.map(\.kind) == [.double, .double])
    #expect(found.first { $0.parameters.first?.label == "value" }?.parameters.first?.isOptional == true)
    #expect(found.first { $0.parameters.first?.label == "count" }?.isCallable == false)
}

@Test func shareLinkAndTabViewAreLeftOut() {
    let found = entries("""
    public struct ShareLink<Label> : View where Label : View {
      public init(item: String, @ViewBuilder label: () -> Label)
    }
    public struct TabView<Content> : View where Content : View {
      public init(@ViewBuilder content: () -> Content)
    }
    """)
    #expect(found.isEmpty)
}

@Test func nativeNavigationIsLeftOutBecauseItPushesIntoTheHostWindow() {
    let found = entries("""
    public struct NavigationStack<Data, Root> : View where Root : View {
      public init(@ViewBuilder root: () -> Root)
    }
    public struct NavigationLink<Label, Destination> : View where Label : View, Destination : View {
      public init(@ViewBuilder destination: () -> Destination, @ViewBuilder label: () -> Label)
    }
    extension View {
      public func navigationDestination(isPresented: Binding<Bool>) -> some View
      public func navigationSplitViewStyle(_ isOn: Bool) -> some View
      public func navigationViewStyle(_ isOn: Bool) -> some View
      public func tabViewStyle(_ isOn: Bool) -> some View
    }
    """)
    #expect(found.isEmpty)
}

@Test func hostSurfaceModifiersAreLeftOut() {
    let found = entries("""
    extension View {
      public func navigationTitle(_ title: String) -> some View
      public func presentationCornerRadius(_ radius: CGFloat?) -> some View
      public func toolbarTitleMenu(_ title: String) -> some View
      public func touchBarItemPrincipal(_ isOn: Bool) -> some View
      public func windowResizeBehavior(_ isOn: Bool) -> some View
      public func dialogPreventsAppTermination(_ isOn: Bool) -> some View
      public func containerBackground(_ isOn: Bool) -> some View
      public func onOpenURL(_ isOn: Bool) -> some View
      public func tabBarMinimizeBehavior(_ isOn: Bool) -> some View
    }
    """)
    #expect(found.isEmpty)
}

@Test func theBridgeHasACaseForEachCallableEntryAndNoOther() {
    var reader = InterfaceReader()
    reader.read(["""
    extension View {
      public func first(_ value: Double) -> some View
      public func first(_ style: Style) -> some View
      public func second() -> some View
    }
    """])
    let bridge = writeBridge(reader.entries)
    for (index, entry) in reader.entries.enumerated() {
        #expect(bridge.contains("case \(index):") == entry.isCallable)
    }
}

@Test func anOptionalWithARealDefaultIsNotCallable() {
    let found = entries("""
    extension View {
      public func glow(_ amount: CGFloat? = 16) -> some View
      public func glow(_ text: String) -> some View
    }
    """)
    #expect(found.filter(\.isCallable).count == 1)
}

@Test func disfavoredOverloadsAreRecorded() {
    let found = entries("""
    extension View {
      @_disfavoredOverload public func glow(_ amount: Double) -> some View
      public func glow(_ amount: Int) -> some View
    }
    """)
    #expect(found.filter(\.isDisfavored).count == 1)
}

@Test func staticValuesAndEnumCasesBecomeValueTypes() {
    var reader = InterfaceReader()
    reader.read(["""
    public struct Tone {
      public static let warm: Tone
      public static let cool: Tone
      public static let count: Int
      public static func mixed() -> Tone
    }
    public enum Side {
      case left
      case custom(Int)
    }
    extension View {
      public func tone(_ tone: Tone, side: Side = .left) -> some View
    }
    """])
    #expect(reader.values == ["Tone": ["cool", "warm"], "Side": ["left"]])
    let bridge = writeBridge(reader.entries, values: reader.values)
    #expect(bridge.contains("case 1: return Tone.warm"))
    #expect(bridge.contains("?? .left"))
}

@Test func shapeStyleValuesKeepTheirTypeAndColorsCanBeQualified() {
    var reader = InterfaceReader()
    reader.read(["""
    public struct Color : ShapeStyle {
    }
    extension Color {
      public static let secondary: Color
    }
    extension ShapeStyle where Self == Color {
      public static var red: Color { get }
    }
    extension ShapeStyle where Self == HierarchicalShapeStyle {
      public static var primary: HierarchicalShapeStyle { get }
    }
    extension View {
      public func paint<S>(_ style: S) -> some View where S : ShapeStyle
      public func tone<T>(_ color: T) -> some View where T : Hashable, T : ShapeStyle
    }
    """])
    #expect(reader.values["AnyShapeStyleValue"] == ["Color.red", "Color.secondary", "primary", "red"])
    #expect(reader.values["ShapeStyleColor"] == ["red"])
    let bridge = writeBridge(reader.entries, values: reader.values, shapeStyleTypes: reader.shapeStyleTypes)
    #expect(bridge.contains("return AnyShapeStyle(HierarchicalShapeStyle.primary)"))
    #expect(bridge.contains("return AnyShapeStyle(tokens.color(\"secondary\") ?? Color.secondary)"))
    #expect(bridge.contains("func value_ShapeStyleColor(_ id: Int, _ tokens: RenderContext) -> Color {"))
}

@Test func aStyleNameDeclaredForTwoTypesIsLeftOut() {
    var reader = InterfaceReader()
    reader.read(["""
    extension ShapeStyle where Self == Color {
      public static var glow: Color { get }
      public static var red: Color { get }
    }
    extension ShapeStyle where Self == HierarchicalShapeStyle {
      public static var glow: HierarchicalShapeStyle { get }
    }
    extension View {
      public func paint<S>(_ style: S) -> some View where S : ShapeStyle
      public func tone<T>(_ color: T) -> some View where T : Hashable, T : ShapeStyle
      public func tint<S>(_ tint: S?) -> some View where S : ShapeStyle
    }
    """])
    #expect(reader.values["AnyShapeStyleValue"] == ["Color.red", "red"])
    #expect(reader.values["ShapeStyleColor"] == ["red"])
    #expect(reader.values["ColorStyleValue"] == ["Color.red"])
    #expect(reader.shapeStyleTypes["glow"] == nil)
    #expect(reader.entries.first { $0.name == "tint" }?.parameters.first?.valueType == "ColorStyleValue")
}

@Test func unavailableEnumCasesAreNotValues() {
    var reader = InterfaceReader()
    reader.read(["""
    public enum Side {
      case left
      @available(macOS, unavailable) case gone
    }
    extension View {
      public func side(_ side: Side) -> some View
    }
    """])
    #expect(reader.values == ["Side": ["left"]])
}

@Test func declarationsNewerThanTheMinimumRecordTheirVersion() {
    var reader = InterfaceReader()
    reader.read(["""
    public enum Side {
      case left
      @available(macOS 27.0, iOS 27.0, *) case modern
    }
    @available(anyAppleOS 27.1, *)
    public struct Glow {
      public static let soft: Glow
    }
    @available(macOS 27.2, *)
    public struct Panel : View {
      public init(_ title: String)
    }
    extension View {
      public func side(_ side: Side) -> some View
      @available(macOS 26.0, *) public func current() -> some View
      @available(macOS 26.1, *) public func later() -> some View
      public func glow(_ glow: Glow) -> some View
    }
    @available(macOS, introduced: 27.0)
    extension View {
      public func grouped() -> some View
    }
    """])
    let versions = Dictionary(uniqueKeysWithValues: reader.entries.map { ("\($0.owner).\($0.name)", $0.introduced) })
    #expect(versions["View.side"] == .some(nil))
    #expect(versions["View.current"] == .some(nil))
    #expect(versions["View.later"] == APIVersion(26, 1))
    #expect(versions["View.glow"] == APIVersion(27, 1))
    #expect(versions["View.grouped"] == APIVersion(27, 0))
    #expect(versions["Panel.init"] == APIVersion(27, 2))
    #expect(reader.valueAvailability["Side"] == ["modern": APIVersion(27, 0)])
    #expect(reader.typeAvailability["Glow"] == APIVersion(27, 1))
}

@Test func theBridgeChecksAvailabilityForNewerDeclarations() {
    var reader = InterfaceReader()
    reader.read(["""
    public enum Side {
      case left
      @available(macOS 27.0, iOS 27.0, *) case modern
    }
    extension View {
      public func side(_ side: Side) -> some View
      @available(macOS 27.1, *) public func later() -> some View
    }
    """])
    let bridge = writeBridge(BindingModel(reader))
    #expect(bridge.contains("if #available(macOS 27.0, iOS 27.0, *) { return Side.modern } else { return Side.left }"))
    #expect(bridge.contains("if #available(macOS 27.1, iOS 27.1, *) { return .chain } else { return .unavailable }"))
    #expect(bridge.contains("if #available(macOS 27.1, iOS 27.1, *) { return view0(base, node, tokens, sink) } else { return sink.take(EmptyView()) }"))
    #expect(bridge.contains("@available(macOS 27.1, iOS 27.1, *)\n@MainActor @inline(never) @_semantics(\"optimize.sil.specialize.generic.never\")\nprivate func view0<V: View, S: ViewSink>(_ base: V,"))
    let table = writeAPITable(BindingModel(reader))
    #expect(table.contains("\"Side\": [\"modern\": APIAvailability(macOS: SystemVersion(27, 0), iOS: SystemVersion(27, 0))]"))
    #expect(table.contains("availability: APIAvailability(macOS: SystemVersion(27, 1), iOS: SystemVersion(27, 1))"))
}

@Test func anAPIOnOnePlatformIsGuardedByThatPlatform() {
    let found = model("""
    public enum Side {
      case left
      @available(macOS, unavailable) case top
    }
    extension View {
      public func side(_ side: Side) -> some View
      @available(iOS, unavailable) public func desk() -> some View
      @available(macOS, unavailable) public func phone() -> some View
    }
    """)
    let names = found.entries.map(\.name)
    let desk = names.firstIndex(of: "desk") ?? -1
    let phone = names.firstIndex(of: "phone") ?? -1
    #expect(found.entries[desk].availability == Availability(macOS: .always, iOS: .unavailable))
    #expect(found.entries[phone].availability == Availability(macOS: .unavailable, iOS: .always))
    let bridge = writeBridge(found)
    #expect(bridge.contains("#if os(macOS)\n    case \(desk): return .chain\n#endif\n"))
    #expect(bridge.contains("#if os(iOS)\n    case \(phone): return .chain\n#endif\n"))
    #expect(bridge.contains("#if os(macOS)\n    case \(desk): return view\(desk)(base, node, tokens, sink)\n#endif\n"))
    #expect(bridge.contains("#if os(macOS)\n@MainActor @inline(never) @_semantics(\"optimize.sil.specialize.generic.never\")\nprivate func view\(desk)<"))
    #expect(bridge.contains("#if os(iOS)\n@MainActor @inline(never) @_semantics(\"optimize.sil.specialize.generic.never\")\nprivate func view\(phone)<"))
    #expect(bridge.contains("#if os(iOS)\n    case 1: return Side.top\n#endif\n    default: return Side.left"))
    let table = writeAPITable(found)
    #expect(table.contains("name: \"desk\", module: \"\", isCallable: true, isText: false, isChartContent: false, isDisfavored: false, parameters: [], availability: APIAvailability(macOS: SystemVersion(26, 0), iOS: nil))"))
    #expect(table.contains("name: \"phone\", module: \"\", isCallable: true, isText: false, isChartContent: false, isDisfavored: false, parameters: [], availability: APIAvailability(macOS: nil, iOS: SystemVersion(26, 0)))"))
    #expect(table.contains("\"Side\": [\"top\": APIAvailability(macOS: nil, iOS: SystemVersion(26, 0))]"))
}

@Test func anAPIIntroducedAtDifferentVersionsChecksEachPlatformsVersion() {
    let found = model("""
    extension View {
      @available(macOS 27.1, iOS 27.0, *) public func later() -> some View
      @available(macOS 26.0, iOS 27.2, *) public func phoneLater() -> some View
    }
    """)
    let bridge = writeBridge(found)
    #expect(bridge.contains("if #available(macOS 27.1, iOS 27.0, *) { return view0(base, node, tokens, sink) }"))
    #expect(bridge.contains("if #available(iOS 27.2, *) { return view1(base, node, tokens, sink) }"))
    #expect(bridge.contains("@available(iOS 27.2, *)\n@MainActor @inline(never) @_semantics(\"optimize.sil.specialize.generic.never\")\nprivate func view1<"))
    let table = writeAPITable(found)
    #expect(table.contains("availability: APIAvailability(macOS: SystemVersion(27, 1), iOS: SystemVersion(27, 0))"))
    #expect(table.contains("availability: APIAvailability(macOS: SystemVersion(26, 0), iOS: SystemVersion(27, 2))"))
}

@Test func aSignatureThatDiffersByPlatformGetsACallForEachPlatform() {
    let found = model("""
    extension View {
      @available(iOS, unavailable) public func pad(_ length: Double) -> some View
      @available(macOS, unavailable) public func pad(_ length: Int) -> some View
    }
    """)
    #expect(found.entries.count == 2)
    let doubleEntry = found.entries.firstIndex { $0.parameters.first?.kind == .double } ?? -1
    let intEntry = found.entries.firstIndex { $0.parameters.first?.kind == .int } ?? -1
    let bridge = writeBridge(found)
    #expect(bridge.contains("#if os(macOS)\n@MainActor @inline(never) @_semantics(\"optimize.sil.specialize.generic.never\")\nprivate func view\(doubleEntry)<V: View, S: ViewSink>(_ base: V, _ node: ViewNode, _ tokens: RenderContext, _ sink: S) -> S.Result {\n    sink.take(base.pad((node.double(1) ?? 0)))\n}\n#endif\n"))
    #expect(bridge.contains("#if os(iOS)\n@MainActor @inline(never) @_semantics(\"optimize.sil.specialize.generic.never\")\nprivate func view\(intEntry)<V: View, S: ViewSink>(_ base: V, _ node: ViewNode, _ tokens: RenderContext, _ sink: S) -> S.Result {\n    sink.take(base.pad((node.int(1) ?? 0)))\n}\n#endif\n"))
}

@Test func keywordNamesAreEscapedOnlyInTheBridge() {
    var reader = InterfaceReader()
    reader.read(["""
    public struct Tone {
      public static let `default`: Tone
    }
    extension View {
      public func tone(_ tone: Tone) -> some View
    }
    """])
    let table = writeAPITable(reader.entries, concreteMethods: [:], values: reader.values)
    #expect(table.contains("\"Tone\": [\"default\"]"))
    #expect(writeBridge(reader.entries, values: reader.values).contains("Tone.`default`"))
}

@Test func fontsAndColorsGoThroughDesignTokens() {
    var reader = InterfaceReader()
    reader.read(["""
    public struct Font {
      public static let title: Font
    }
    public struct Color {
      public static let red: Color
    }
    extension View {
      public func font(_ font: Font?) -> some View
      public func paint(_ color: Color) -> some View
    }
    """])
    let bridge = writeBridge(reader.entries, values: reader.values)
    #expect(bridge.contains("tokens.font(\"title\") ?? Font.title"))
    #expect(!bridge.contains("DesignTokens"))
    #expect(bridge.contains("tokens.color(\"red\") ?? Color.red"))
}

@Test func anActionClosureBecomesACall() {
    var reader = InterfaceReader()
    reader.read(["""
    public struct Button<Label> : View where Label : View {
      public init(action: @escaping @MainActor () -> Void, @ViewBuilder label: () -> Label)
    }
    extension Button where Label == Text {
      public init(_ title: LocalizedStringKey, action: @escaping @MainActor () -> Void)
    }
    extension Button where Label == Image {
      public init(systemName: String, action: @escaping @MainActor () -> Void)
    }
    extension View {
      public func tapped(perform: @escaping () -> Void) -> some View
    }
    """])
    #expect(reader.entries.filter(\.isCallable).count == 3)
    #expect(writeBridge(reader.entries).contains("{ tokens.perform(node.action("))
}

@Test func theRecursiveRenderFunctionsOnlyDispatch() {
    let bridge = writeBridge(entries("""
    public struct VStack<Content> : View where Content : View {
      public init(spacing: CGFloat? = nil, @ViewBuilder content: () -> Content)
    }
    extension View {
      public func padding(_ length: CGFloat) -> some View
    }
    public struct Text : View {
      public init(verbatim content: String)
    }
    extension Text {
      public func bold() -> Text
    }
    public struct Image : View {
      public init(systemName: String)
    }
    extension Image {
      public func resizable() -> Image
    }
    public struct PointMark {
      public init<X, Y>(x: PlottableValue<X>, y: PlottableValue<Y>) where X : Plottable, Y : Plottable
    }
    extension PointMark : ChartContent {}
    extension ChartContent {
      public func opacity(_ value: Double) -> some ChartContent
    }
    """))
    let dispatchers = bridge.components(separatedBy: "\n}\n").filter { $0.contains("func render") || $0.contains("func buildLeaf<") || $0.contains("func applyModifier<") || $0.contains("func chainStep(") }
    #expect(dispatchers.count == 6)
    for dispatcher in dispatchers {
        let cases = dispatcher.split(separator: "\n").filter { $0.contains("case ") }
        #expect(!cases.isEmpty)
        #expect(cases.allSatisfy {
            $0.contains("return view") || $0.contains("return text") || $0.contains("return .chain")
                || $0.contains("return chart") || $0.contains("return sink.takeErased(tokens.chart(view")
                || $0.contains("return image") || $0.contains("return sink.take(image")
                || $0.contains("return tokens.erasesEachNode ? sink.takeErased(specialView(node, tokens)) : sink.take(text")
        })
    }
    #expect(bridge.contains("@inline(never) @_semantics(\"optimize.sil.specialize.generic.never\")\nprivate func view"))
    #expect(bridge.contains("@inline(never)\nprivate func text"))
    #expect(bridge.contains("@inline(never)\nprivate func chart"))
    #expect(bridge.contains("@inline(never)\nprivate func image"))
    #expect(bridge.contains("renderImage(node.view(0), tokens).resizable()"))
}

private let chartInterface = """
public struct Chart<Content> : View where Content : ChartContent {
  public init(@ChartContentBuilder content: () -> Content)
}
public struct BarMark {
  public init<X, Y>(xStart: PlottableValue<X>, xEnd: PlottableValue<X>, y: PlottableValue<Y>) where X : Plottable, Y : Plottable
  public init(x: PlottableValue<some Plottable>, y: Double)
}
extension BarMark : ChartContent {}
public struct BarPlot<Content> {
  public init(content: () -> Content)
}
extension BarPlot : ChartContent where Content : ChartContent {}
extension ChartContent {
  public func foregroundStyle<D>(by value: PlottableValue<D>) -> some ChartContent where D : Plottable
  public func opacity(_ value: Double) -> some View
}
extension ChartContent where Self : VectorizedChartContent {
  public func symbolSize(_ size: CGFloat) -> some ChartContent
}
"""

@Test func chartContentIsReadWithItsPlottableGroups() throws {
    var reader = InterfaceReader()
    reader.read([chartInterface], modules: ["Charts"])
    let found = reader.entries
    #expect(found.allSatisfy { $0.module == "Charts" })
    let chart = try #require(found.first { $0.owner == "Chart" })
    #expect(chart.result == .view)
    #expect(chart.parameters.map(\.kind) == [.chartBuilder])
    let range = try #require(found.first { $0.owner == "BarMark" && $0.parameters.count == 3 })
    #expect(range.result == .chartContent)
    #expect(range.parameters.map(\.kind) == [.plottable, .plottable, .plottable])
    #expect(range.parameters.map(\.group) == ["X", "X", "Y"])
    let opaque = try #require(found.first { $0.owner == "BarMark" && $0.parameters.count == 2 })
    #expect(opaque.parameters.first?.kind == .plottable)
    #expect(opaque.parameters.first?.group == "OpaquePlottable")
    let byValue = try #require(found.first { $0.owner == "ChartContent" && $0.name == "foregroundStyle" })
    #expect(byValue.result == .chartContent)
    #expect(byValue.parameters.first?.group == "D")
    #expect(range.parameters.map(\.acceptsDates) == [true, true, true])
    #expect(opaque.parameters.first?.acceptsDates == false)
    #expect(byValue.parameters.first?.acceptsDates == false)
    #expect(!found.contains { $0.owner == "BarPlot" })
    #expect(!found.contains { $0.name == "opacity" || $0.name == "symbolSize" })
}

@Test func chartContentOpensEveryPlottableGroupInTheBridge() {
    var reader = InterfaceReader()
    reader.read([chartInterface], modules: ["Charts"])
    let bridge = writeBridge(reader.entries)
    #expect(bridge.hasPrefix("import Charts\n"))
    let rangeFunction = bridge.components(separatedBy: "\n}\n").first { $0.contains("BarMark(xStart:") } ?? ""
    #expect(rangeFunction.components(separatedBy: "return AnyChartContent(").count - 1 == 16)
    #expect(rangeFunction.contains("case (.date, .double): return AnyChartContent(BarMark(xStart: node.plottable(0, as: Date.self), xEnd: node.plottable(1, as: Date.self), y: node.plottable(2, as: Double.self)"))
    let byValueFunction = bridge.components(separatedBy: "\n}\n").first { $0.contains(".foregroundStyle(by:") } ?? ""
    #expect(byValueFunction.components(separatedBy: "return AnyChartContent(").count - 1 == 3)
    #expect(!byValueFunction.contains("Date.self"))
    #expect(rangeFunction.contains("xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Int.self), y: node.plottable(2, as: Double.self)"))
    #expect(!rangeFunction.contains("xStart: node.plottable(0, as: Int.self), xEnd: node.plottable(1, as: Double.self)"))
    #expect(bridge.contains("{ ChartChildren(nodes: node.views(0), tokens: tokens) }"))
    let chartIndex = reader.entries.firstIndex { $0.owner == "Chart" } ?? -1
    #expect(bridge.contains("case \(chartIndex): return sink.takeErased(tokens.chart(view\(chartIndex)(node, tokens)))"))
    #expect(bridge.components(separatedBy: "tokens.chart(").count == 2)
}

@Test func exactlyTheControlsAreDispatchedForDecoration() {
    var reader = InterfaceReader()
    reader.read(["""
    public struct Button<Label> : View where Label : View {
      public init(action: @escaping @MainActor () -> Void, @ViewBuilder label: () -> Label)
    }
    public struct Toggle<Label> : View where Label : View {
      public init(isOn: Binding<Bool>, @ViewBuilder label: () -> Label)
    }
    public struct TextField<Label> : View where Label : View {
      public init(text: Binding<String>, @ViewBuilder label: () -> Label)
    }
    public struct VStack<Content> : View where Content : View {
      public init(spacing: CGFloat? = nil, @ViewBuilder content: () -> Content)
    }
    extension View {
      public func padding(_ length: CGFloat) -> some View
    }
    """])
    let bridge = writeBridge(reader.entries)
    #expect(reader.entries.filter { $0.isCallable && $0.result == .view }.count == 5)
    for (index, entry) in reader.entries.enumerated() where entry.isCallable && entry.result == .view {
        let isControl = ["Button", "Toggle", "TextField"].contains(entry.owner)
        let function = bridge.components(separatedBy: "\n}\n").first { $0.contains("private func view\(index)<") } ?? ""
        let wrapped = function.contains("tokens.control(") && function.contains(", node, sink)")
        let plain = function.contains("    sink.take(")
        #expect(wrapped == isControl, "\(entry.owner).\(entry.name)")
        #expect(plain == !isControl, "\(entry.owner).\(entry.name)")
    }
}

@Test func onlyControlsTakeBindings() {
    var reader = InterfaceReader()
    reader.read(["""
    public struct Toggle<Label> : View where Label : View {
      public init(isOn: Binding<Bool>, @ViewBuilder label: () -> Label)
    }
    public struct TextField<Label> : View where Label : View {
    }
    extension TextField where Label == Text {
      public init(_ titleKey: LocalizedStringKey, text: Binding<String>)
      public init(_ titleKey: LocalizedStringKey, text: Binding<Int>)
    }
    public struct Knob<Label> : View where Label : View {
      public init<V>(value: Binding<V>, @ViewBuilder label: () -> Label) where V : BinaryFloatingPoint
    }
    public struct Slider<Label> : View where Label : View {
      public init(value: Binding<Int>, @ViewBuilder label: () -> Label)
    }
    extension View {
      public func sheet(isPresented: Binding<Bool>, @ViewBuilder content: () -> Text) -> some View
      public func searchable(text: Binding<String>) -> some View
    }
    """])
    let kinds = reader.entries.map { entry in "\(entry.owner).\(entry.name) \(entry.parameters.map(\.kind.rawValue)) \(entry.isCallable)" }
    #expect(kinds.contains("Toggle.init [\"boolBinding\", \"viewBuilder\"] true"))
    #expect(kinds.contains("TextField.init [\"localizedKey\", \"stringBinding\"] true"))
    #expect(kinds.contains("TextField.init [\"localizedKey\", \"unsupportedConcrete\"] false"))
    #expect(!kinds.contains { $0.hasPrefix("Knob.") || $0.hasPrefix("Slider.") || $0.hasPrefix("View.") })
    let bridge = writeBridge(reader.entries)
    #expect(bridge.contains("isOn: (tokens.boolBinding(node, 0) ?? Binding.constant(false))"))
    #expect(bridge.contains("text: (tokens.stringBinding(node, 1) ?? Binding.constant(\"\"))"))
}

@Test func someParametersAreTreatedAsGeneric() {
    let found = entries("""
    extension View {
      public func glow(_ amount: Double) -> some View
      public func glow(_ style: some Hashable) -> some View
    }
    """)
    #expect(found.contains { $0.parameters.first?.kind == .unsupportedGeneric })
}

@Test func namesOnConcreteTypesAreRecorded() {
    var reader = InterfaceReader()
    reader.read(["""
    public struct Paint : View {
      public init()
      public func glow() -> Paint
    }
    public protocol InsetShape : Shape {}
    public struct Circle : InsetShape, View {
      public init()
    }
    extension Shape {
      public func trim() -> TrimmedShape
    }
    """])
    #expect(reader.concreteMethods == ["Paint": ["glow"], "Circle": ["trim"]])
}

@Test func onlyAViewBuilderAttributeMakesAViewBuilder() {
    let found = entries("""
    public struct Holder<Content> : View where Content : View {
      @_disfavoredOverload public init(@RowBuilder rows: () -> Content)
      public init(@ContentBuilder content: () -> Content)
    }
    """)
    #expect(found.first { $0.parameters.first?.label == "rows" }?.parameters.first?.kind == .unsupportedBuilder)
    #expect(found.first { $0.parameters.first?.label == "content" }?.parameters.first?.kind == .viewBuilder)
}

@Test func anExtensionForAnotherKindOfContentIsLeftOut() {
    let found = entries("""
    public struct Holder<Content> {
    }
    extension Holder : View where Content : View {
    }
    extension Holder where Content : RowContent {
      public init(_ title: String, @RowBuilder rows: () -> Content)
    }
    extension Holder where Content : Hashable {
      public init(tagged: String, @ViewBuilder content: () -> Content)
    }
    extension Holder {
      public init(_ title: String, @ViewBuilder content: () -> Content)
    }
    """)
    #expect(found.count == 2)
    #expect(found.filter(\.isCallable).count == 2)
}

@Test func theCallableViewTypesAreReviewedOnEachRegeneration() throws {
    let sdk = try #require(sdkPath())
    var reader = InterfaceReader()
    reader.read(frameworkInterfaces(sdk: sdk).compactMap { try? String(contentsOfFile: $0, encoding: .utf8) }, modules: bindingFrameworks)
    let owners = Set(reader.entries.filter { $0.isCallable && $0.isInitializer }.map(\.owner))
    let reviewed: Set<String> = [
        "Angle", "AngularGradient", "AnyShape", "AreaMark", "ArrangementView", "BarMark", "Button", "Capsule", "Chart", "Circle",
        "Color", "ConcentricRectangle", "ContainerRelativeShape", "ContentUnavailableView", "ControlGroup", "DefaultGlassEffectShape", "DisclosureGroup",
        "Divider", "EdgeInsets", "Ellipse", "EllipticalGradient", "EmptyView", "Form", "Gauge", "GlassEffectContainer", "Gradient", "Grid",
        "GridItem", "GridRow", "Group", "GroupBox", "HStack", "Image", "Label", "LabeledContent", "LazyHGrid", "LazyHStack", "LazyVGrid",
        "LazyVStack", "LinearGradient",
        "LineMark", "List", "MarkDimension", "Menu", "MenuButton", "Path", "PointMark", "ProgressView",
        "RadialGradient", "Rectangle", "RectangleMark", "RoundedRectangle", "RuleMark", "ScrollView", "Section", "SectorMark", "Slider", "Spacer",
        "Stepper", "Text", "TextEditor", "TextField", "Toggle", "UnevenRoundedRectangle", "UnitPoint", "VStack", "ViewThatFits", "ZStack",
    ]
    #expect(owners.subtracting(reviewed).isEmpty, "check these new types against AGENTS.md Capabilities, then add them: \(owners.subtracting(reviewed).sorted())")
    #expect(reviewed.subtracting(owners).isEmpty, "these types are no longer callable: \(reviewed.subtracting(owners).sorted())")
}

@Test func numberGenericsAreSpecializedToIntAndDouble() {
    let found = entries("""
    public struct Stepper<Label> : View where Label : View {
      public init<V>(value: Binding<V>, in bounds: ClosedRange<V>, step: V.Stride = 1, @ViewBuilder label: () -> Label) where V : Strideable
    }
    public struct Slider<Label> : View where Label : View {
      public init<V>(value: Binding<V>, in bounds: ClosedRange<V> = 0...1) where V : BinaryFloatingPoint, V.Stride : BinaryFloatingPoint
      public init<V>(value: Binding<V>, in bounds: ClosedRange<V>, step: V.Stride = 1) where V : BinaryFloatingPoint, V.Stride : BinaryFloatingPoint
      public init<V>(value: Binding<V>, in bounds: ClosedRange<V> = 0...1, enabledBounds: ClosedRange<V>? = nil, @ViewBuilder label: () -> Label) where V : BinaryFloatingPoint, V.Stride : BinaryFloatingPoint
    }
    public struct Meter : View {
      public init<V>(value: Binding<V>) where V : BinaryFloatingPoint
    }
    """)
    let shapes = found.map { "\($0.owner) \($0.parameters.map(\.kind.rawValue).joined(separator: ","))" }.sorted()
    #expect(shapes == [
        "Slider doubleBinding,doubleRange",
        "Slider doubleBinding,doubleRange,double",
        "Stepper doubleBinding,doubleRange,double,viewBuilder",
        "Stepper intBinding,intRange,int,viewBuilder",
    ])
}

@Test func specializationKeepsOnlyTypesThatMeetEveryConstraint() {
    let found = entries("""
    public struct Stepper<Label> : View where Label : View {
      public init<V>(value: Binding<V>, @ViewBuilder label: () -> Label) where V : Strideable, V.Stride : BinaryFloatingPoint
      public init<V>(count: Binding<V>, @ViewBuilder label: () -> Label) where V : Strideable, V : Unknowable
    }
    """)
    let shapes = found.map { "\($0.parameters.first?.label ?? "_") \($0.parameters.first?.kind.rawValue ?? "")" }.sorted()
    #expect(shapes == ["count unsupportedConcrete", "value doubleBinding"])
}

@Test func styleProtocolGenericsTakeTheProtocolsStaticStyles() {
    var reader = InterfaceReader()
    reader.read(["""
    public protocol PrimitiveButtonStyle {}
    public protocol ButtonStyle {}
    public protocol WindowStyle {}
    public protocol MenuStyle {}
    public struct Label<Title> : View where Title : View {
      public init<F>(_ title: String, value: F.FormatInput, format: F) where F : FormatStyle
      public init(_ title: String)
    }
    extension View {
      public func menuStyle<S>(_ style: S, other: S) -> some View where S : MenuStyle
      public func buttonStyle<S>(_ style: S) -> some View where S : PrimitiveButtonStyle
      public func buttonStyle<S>(_ style: S) -> some View where S : ButtonStyle
      public func presentedWindowStyle<S>(_ style: S) -> some View where S : WindowStyle
    }
    extension PrimitiveButtonStyle where Self == BorderedButtonStyle {
      public static var bordered: BorderedButtonStyle { get }
    }
    extension PrimitiveButtonStyle where Self == PlainButtonStyle {
      public static var plain: PlainButtonStyle { get }
      public static func plain(tinted: Bool) -> PlainButtonStyle
    }
    extension WindowStyle where Self == HiddenTitleBarWindowStyle {
      public static var hiddenTitleBar: HiddenTitleBarWindowStyle { get }
    }
    extension MenuStyle where Self == ButtonMenuStyle {
      public static var button: ButtonMenuStyle { get }
    }
    extension FormatStyle where Self == Date.FormatStyle {
      public static var dateTime: Date.FormatStyle { get }
    }
    """], modules: ["SwiftUI"])
    #expect(reader.styleValues == ["PrimitiveButtonStyle": ["bordered", "plain"]])
    let styles = reader.entries.filter { $0.owner == "View" }.map { "\($0.name) \($0.parameters.first?.valueType ?? "") \($0.parameters.first?.kind.rawValue ?? "")" }.sorted()
    #expect(styles == ["buttonStyle PrimitiveButtonStyle styleValue"])
    let format = reader.entries.first { $0.parameters.contains { $0.label == "format" } }
    #expect(format?.parameters.last?.kind == .unsupportedGeneric)
    let bridge = writeBridge(reader.entries, styleValues: reader.styleValues)
    #expect(bridge.contains("case 1: return sink.take(base.buttonStyle(.plain))"))
    #expect(bridge.contains("default: return sink.take(base.buttonStyle(.bordered))"))
}

@Test func groupedFormStyleIsReadNowThatFormsCountTowardTheNestingLimit() {
    var reader = InterfaceReader()
    reader.read(["""
    public protocol FormStyle {}
    extension View {
      public func formStyle<S>(_ style: S) -> some View where S : FormStyle
    }
    extension FormStyle where Self == ColumnsFormStyle {
      public static var columns: ColumnsFormStyle { get }
    }
    extension FormStyle where Self == GroupedFormStyle {
      public static var grouped: GroupedFormStyle { get }
    }
    """], modules: ["SwiftUI"])
    #expect(reader.styleValues == ["FormStyle": ["columns", "grouped"]])
}

@Test func onlySwiftUIStyleProtocolsWithoutDefaultsOrCollisionsAreBridged() {
    var reader = InterfaceReader()
    reader.read(["""
    public protocol MenuStyle {}
    public protocol FooStyle {}
    public struct Label<Title> : View where Title : View {
      public init<F>(_ title: String, value: Int, format: F) where F : FormatStyle
      public init(_ title: String)
    }
    extension View {
      public func menuStyle<S>(_ style: S = .button) -> some View where S : MenuStyle
      public func fooStyle<S>(_ style: S) -> some View where S : FooStyle
    }
    extension MenuStyle where Self == ButtonMenuStyle {
      public static var button: ButtonMenuStyle { get }
    }
    extension FooStyle {
      public static var a: FooStyle { get }
    }
    extension FooStyle where Self == BarFooStyle {
      public static var b: BarFooStyle { get }
    }
    """, """
    public protocol FormatStyle {}
    extension FormatStyle where Self == Date.FormatStyle {
      public static var dateTime: Date.FormatStyle { get }
    }
    """], modules: ["SwiftUI", "Foundation"])
    #expect(!reader.entries.contains { $0.name == "menuStyle" || $0.name == "fooStyle" })
    let format = reader.entries.first { $0.parameters.contains { $0.label == "format" } }
    #expect(format?.parameters.last?.kind == .unsupportedGeneric)
    #expect(reader.styleValues["FormatStyle"] == nil)
}

@Test func aViewGenericModifierParameterTakesAViewAndAnInitializerParameterDoesNot() {
    let found = entries("""
    public struct Panel<Header> : View where Header : View {
      public init(header: Header)
      public init(title: String)
    }
    extension View {
      public func halo<V>(_ content: V, radius: Double = 1) -> some View where V : View
      public func halo<V>(_ content: V?) -> some View where V : View
    }
    """)
    let modifier = found.first { $0.name == "halo" && $0.parameters.count == 2 }
    #expect(modifier?.parameters.first?.kind == .viewValue)
    #expect(modifier?.isCallable == true)
    #expect(found.first { $0.name == "halo" && $0.parameters.count == 1 }?.parameters.first?.kind == .unsupportedGeneric)
    #expect(found.first { $0.owner == "Panel" && $0.parameters.first?.label == "header" }?.parameters.first?.kind == .unsupportedGeneric)
    #expect(writeBridge(found).contains("renderView(node.view(1), tokens)"))
}

@Test func modifiersThatActOnTheNearestStackOrPresentationApplyOnlyInsideOnesTheProgramOwns() {
    var reader = InterfaceReader(platform: .iOS)
    reader.read(["""
    extension View {
      public func interactiveDismissDisabled(_ isDisabled: Bool = true) -> some View
      public func navigationBarBackButtonHidden(_ hidesBackButton: Bool = true) -> some View
      public func opacity(_ opacity: Double) -> some View
    }
    """])
    let bridge = writeBridge(reader.entries)
    let index = { (name: String) in reader.entries.firstIndex { $0.name == name } ?? -1 }
    #expect(bridge.contains("case \(index("interactiveDismissDisabled")): return tokens.ownsPresentation ? .chain : .receiverOnly"))
    #expect(bridge.contains("case \(index("navigationBarBackButtonHidden")): return tokens.ownsNavigationStack ? .chain : .receiverOnly"))
    #expect(bridge.contains("case \(index("opacity")): return .chain"))
    #expect(bridge.contains("case \(index("opacity")): return view\(index("opacity"))(base, node, tokens, sink)"))
    #expect(modifiersActingOnTheNearestStack.union(modifiersActingOnTheNearestPresentation).isSubset(of: nativeModifiersOnIOS))
}

@Test func reservingLineLimitsAreCappedInTheBridge() {
    var reader = InterfaceReader()
    reader.read(["""
    extension View {
      public func lineLimit(_ limit: Int, reservesSpace: Bool) -> some View
      public func lineLimit(_ limit: ClosedRange<Int>) -> some View
      public func lineLimit(_ number: Int?) -> some View
    }
    """])
    let bridge = writeBridge(reader.entries)
    #expect(bridge.contains("lineLimit(cappedLineLimit((node.int(1) ?? 0)), reservesSpace:"))
    #expect(bridge.contains("lineLimit(cappedLineLimit((node.intRange(1) ?? 0...1)))"))
    #expect(bridge.contains("lineLimit(node.int(1))"))
}

@Test func everyGeneratedLookupOfANameMissesTheHostBundle() throws {
    let bridge = try String(contentsOf: repositoryRoot.appending(path: "Sources/EngineSwiftUI/Generated/SwiftUIBridge.swift"), encoding: .utf8)
    let lines = bridge.split(separator: "\n").map(String.init)
    let keyLines = lines.filter { $0.contains("node.key(") }
    let leaking = keyLines.filter { !$0.contains("isolatedText(node.key(") && !$0.contains("node.key(1, tokens).map(isolatedText)") && !$0.contains("bundle: resourceBundle(node.argumentValue(") }
    #expect(!keyLines.isEmpty)
    #expect(leaking.isEmpty, "keys looked up in the host bundle: \(leaking)")
    let directAssets = lines.filter { !$0.contains("packageColor(") && !$0.contains("packageImage(") }
        .filter { $0.contains("Image((node.string(0)") || $0.contains("Image(decorative: (node.string(0)") || $0.contains("Color((node.string(0)") }
    #expect(directAssets.isEmpty, "assets looked up by SwiftUI in a bundle: \(directAssets)")
    let namedAssets = lines.filter { $0.contains("packageColor(") || $0.contains("packageImage(") }
    #expect(!namedAssets.isEmpty)
    #expect(namedAssets.allSatisfy { $0.contains("node.argumentValue(") }, "assets looked up without the program's resources: \(namedAssets)")
    let imageNames = lines.filter { $0.contains("image: ") && !$0.contains("systemImage: ") && $0.contains("node.string(") }
    #expect(imageNames.allSatisfy { $0.contains("programImageResource(") }, "image names looked up in the host bundle: \(imageNames)")
    #expect(!bridge.contains("Font.custom("))
}

@Test func handWrittenBridgeTitlesMissTheHostBundle() throws {
    let directory = repositoryRoot.appending(path: "Sources/EngineSwiftUI")
    let files = try FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil).filter { $0.pathExtension == "swift" }
    let titledLiteral = try Regex(#"\b(Text|Button|Label|Toggle|TextField|SecureField|Section|Menu|Link|LabeledContent|GroupBox|DisclosureGroup|Picker|Stepper|Tab|Slider|DatePicker|ColorPicker|ProgressView|Gauge|ContentUnavailableView|ShareLink|NavigationLink|ControlGroup)\("[^"]"#)
    let titledModifier = try Regex(#"\.(help|navigationTitle|navigationSubtitle|accessibilityLabel|accessibilityHint|accessibilityValue|badge|searchable|alert|confirmationDialog)\("[^"]"#)
    let resourceLiteral = try Regex(#"LocalizedStringResource\((stringLiteral:\s*)?""#)
    var leaking: [String] = []
    for file in files {
        let lines = try String(contentsOf: file, encoding: .utf8).split(separator: "\n").map(String.init)
        for (number, line) in lines.enumerated() where line.contains(titledLiteral) || line.contains(titledModifier) || line.contains(resourceLiteral) {
            leaking.append("\(file.lastPathComponent):\(number + 1): \(line.trimmingCharacters(in: .whitespaces))")
        }
    }
    #expect(!files.isEmpty)
    #expect(leaking.isEmpty, "literal titles looked up in the host bundle: \(leaking)")
}

@Test func aBundleParameterIsFilledWithTheProgramBundle() {
    var reader = InterfaceReader()
    reader.read(["""
    extension View {
      public func named(_ name: Swift.String, bundle: Foundation.Bundle? = nil) -> some View
      public func titled(_ key: SwiftUICore.LocalizedStringKey) -> some View
    }
    """])
    let bridge = writeBridge(reader.entries)
    #expect(bridge.contains(".named((node.string(1) ?? \"\"), bundle: resourceBundle(node.argumentValue(2), tokens))"))
    #expect(bridge.contains(".titled(isolatedText(node.key(1, tokens) ?? LocalizedStringKey(\"\")))"))
}

@Test func onlyMarkInitializersTakeDates() throws {
    for platform in [InterfacePlatform.macOS, .iOS] {
        var reader = InterfaceReader(platform: platform)
        reader.read(try interfaces(platform), modules: bindingFrameworks)
        let takingDates = reader.entries.filter { $0.parameters.contains(where: \.acceptsDates) }
        let initializers = takingDates.filter { $0.isInitializer }
        #expect(initializers.count == takingDates.count)
        #expect(Set(takingDates.map(\.owner)) == ["AreaMark", "BarMark", "LineMark", "PointMark", "RectangleMark", "RuleMark"])
        let labels = Set(takingDates.flatMap { $0.parameters.filter(\.acceptsDates).compactMap(\.label) })
        #expect(labels == ["x", "y", "xStart", "xEnd", "yStart", "yEnd"])
    }
}

private func generatedBridge() throws -> String {
    try String(contentsOf: repositoryRoot.appending(path: "Sources/EngineSwiftUI/Generated/SwiftUIBridge.swift"), encoding: .utf8)
}

private func generatedFunction(_ name: String, in bridge: String) -> String {
    guard let start = bridge.range(of: "\nfunc \(name)") else { return "" }
    let rest = bridge[start.lowerBound...]
    guard let end = rest.range(of: "\n}\n") else { return "" }
    return String(rest[..<end.upperBound])
}

private func casesWithGuards(_ function: String) -> [String] {
    var guardLine = ""
    var cases: [String] = []
    for line in function.split(separator: "\n", omittingEmptySubsequences: false) {
        if line.hasPrefix("#if ") { guardLine = String(line) }
        if line.hasPrefix("#endif") { guardLine = "" }
        guard line.hasPrefix("    case "), let colon = line.firstIndex(of: ":") else { continue }
        cases.append("\(guardLine) \(line[..<colon])")
    }
    return cases
}

@Test func everyChainedModifierHasAnApplyCaseUnderTheSameGuards() throws {
    let bridge = try generatedBridge()
    let chained = casesWithGuards(generatedFunction("chainStep(", in: bridge).split(separator: "\n", omittingEmptySubsequences: false).filter { !$0.hasPrefix("    case ") || $0.contains(".chain") }.joined(separator: "\n"))
    let applied = casesWithGuards(generatedFunction("applyModifier<", in: bridge))
    #expect(!chained.isEmpty)
    #expect(chained == applied)
    #expect(!generatedFunction("applyModifier<", in: bridge).contains("default: return sink.take(base)"))
    #expect(generatedFunction("applyModifier<", in: bridge).contains("default: return sink.takeErased(unbridgedModifier(node))"))
}

@Test func everyModifierThatCanBuildSeveralTypesFoldsAVariantIntoItsChainSignature() throws {
    let bridge = try generatedBridge()
    let variants = Set(casesWithGuards(generatedFunction("typeVariant(", in: bridge)).map { $0.split(separator: " ").last.map(String.init) ?? "" })
    let functions = bridge.components(separatedBy: "\nprivate func view").dropFirst()
    var branching: [String] = []
    for function in functions where function.contains("<V: View, S: ViewSink>(_ base: V,") || function.contains("<S: ViewSink>(_ node: ViewNode,") {
        let body = function.components(separatedBy: "\n}\n").first ?? ""
        guard body.contains("switch ") else { continue }
        branching.append(String(body.prefix { $0.isNumber }))
    }
    let containers = bridge.components(separatedBy: "\nprivate func container").dropFirst()
    for container in containers {
        let body = container.components(separatedBy: "\n}\n").first ?? ""
        guard body.contains("switch ") else { continue }
        branching.append(String(body.prefix { $0.isNumber }))
    }
    #expect(branching.count > 10)
    for index in branching {
        #expect(variants.contains(index), "view\(index) switches between types but folds no variant into its chain signature")
    }
}
