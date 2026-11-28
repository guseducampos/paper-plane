#if DEBUG
import Engine
@testable import EngineSwiftUI
import EngineVM
import SwiftUI
import Testing
import TestBootstrap
import ViewSnapshot

private func program(_ body: String) -> String {
    """
    import SwiftUI

    struct ContentView: View {
        var body: some View {
            \(body)
        }
    }
    """
}

@MainActor
private func rootNode(_ body: String) throws -> ViewNode {
    guard case .compiled(let compiled) = compileProgram(source: program(body)) else {
        throw TypedBridgeTestFailure.rejected(body)
    }
    guard case .rendered(let node) = evaluateRootView(compiled).outcome else {
        throw TypedBridgeTestFailure.noView(body)
    }
    return node
}

private enum TypedBridgeTestFailure: Error {
    case rejected(String)
    case noView(String)
}

@MainActor
private func context(_ shape: BridgeShape) -> RenderContext {
    var context = RenderContext(design: DesignTokens(), owner: RenderOwner(), perform: { _ in }, write: { _, _ in })
    context.erasesEachNode = shape == .erased
    return context
}

private func storedType(of view: AnyView) -> String {
    let storage = Mirror(reflecting: view).children.first { $0.label == "storage" }?.value
    let name = storage.map { String(describing: type(of: $0)) } ?? ""
    let prefix = "AnyViewStorage<"
    guard name.hasPrefix(prefix), name.hasSuffix(">") else { return name }
    return String(name.dropFirst(prefix.count).dropLast())
}

private func chosenBranch(_ view: Any) -> String {
    var value = view
    while String(describing: type(of: value)).hasPrefix("_ConditionalContent<") {
        guard let storage = Mirror(reflecting: value).children.first?.value,
              let content = Mirror(reflecting: storage).children.first?.value else { break }
        value = content
    }
    return String(describing: type(of: value))
}

private func occurrences(of part: String, in text: String) -> Int {
    text.components(separatedBy: part).count - 1
}

@MainActor
@Test("The typed bridge builds one value for a modifier chain, and the erased bridge erases each node")
func typedAndErasedShapesOfAModifierChain() throws {
    let node = try rootNode("Text(\"a\").padding(1).opacity(0.5)")
    #expect(storedType(of: renderView(node, context(.typed))) == "ModifiedContent<ModifiedContent<Text, _PaddingLayout>, _OpacityEffect>")
    #expect(storedType(of: renderView(node, context(.erased))) == "ModifiedContent<AnyView, _OpacityEffect>")
}

@MainActor
@Test("Past the limit on distinct typed chains a new chain is drawn erased, and a known chain stays typed")
func typedChainsPastTheBudgetAreErased() throws {
    let known = try rootNode("Text(\"a\").padding(1).opacity(0.5)")
    _ = renderView(known, context(.typed))
    let saved = TypedChainBudget.limit
    defer { TypedChainBudget.limit = saved }
    TypedChainBudget.limit = TypedChainBudget.spent
    let fresh = try rootNode("Text(\"a\").blur(radius: 1).opacity(0.25).padding(3)")
    #expect(storedType(of: renderView(fresh, context(.typed))) == "ModifiedContent<AnyView, _PaddingLayout>")
    #expect(storedType(of: renderView(known, context(.typed))) == "ModifiedContent<ModifiedContent<Text, _PaddingLayout>, _OpacityEffect>")
}

@MainActor
private func admittedSignatures(drawing bodies: [String]) throws -> (types: Set<String>, admitted: Int) {
    let saved = TypedChainBudget.limit
    defer { TypedChainBudget.limit = saved }
    TypedChainBudget.limit = .max
    let nodes = try bodies.map(rootNode)
    let before = TypedChainBudget.count
    let types = Set(nodes.map { storedType(of: renderView($0, context(.typed))) })
    return (types, TypedChainBudget.count - before)
}

@MainActor
@Test("Every distinct type a chain can build counts as its own signature: styles, shapes and leaves")
func chainSignaturesCountEveryType() throws {
    let styles = ["bordered", "borderless", "plain", "borderedProminent", "link"]
    var triples: [String] = []
    for first in styles {
        for second in styles where triples.count < 20 {
            triples.append("Button(\"b\") { }.buttonStyle(.\(first)).buttonStyle(.\(second)).buttonStyle(.\(styles[(styles.firstIndex(of: first)! + styles.firstIndex(of: second)!) % styles.count]))")
        }
    }
    let styled = try admittedSignatures(drawing: triples)
    #expect(styled.types.count == 20)
    #expect(styled.admitted == 20, "\(styled.admitted) signatures for 20 types")
    let shapes = ["Capsule()", "Circle()", "Rectangle()", "RoundedRectangle(cornerRadius: 3)"].map { "Text(\"s\").background(Color.red, in: \($0)).padding(1)" }
    let shaped = try admittedSignatures(drawing: shapes)
    #expect(shaped.types.count == 4)
    #expect(shaped.admitted == 4, "\(shaped.admitted) signatures for 4 types")
    let leaves = ["Text(\"l\").padding(2)", "Image(systemName: \"star\").padding(2)", "Color.red.padding(2)", "Circle().padding(2)"]
    let leafed = try admittedSignatures(drawing: leaves)
    #expect(leafed.types.count == 4)
    #expect(leafed.admitted == 4, "\(leafed.admitted) signatures for 4 leaves")
}

@MainActor
@Test("A control reaches the sink typed without a decorator, and erased and decorated with one, under typed modifiers either way")
func controlsWithAndWithoutADecorator() throws {
    var decorated = context(.typed)
    decorated.decorateControl = { control, _ in AnyView(control.padding(7)) }
    let button = try rootNode("Button(\"b\") { }")
    #expect(storedType(of: renderView(button, context(.typed))).hasPrefix("Button<"))
    #expect(storedType(of: renderView(button, decorated)) == "ModifiedContent<AnyView, _PaddingLayout>")
    let faded = try rootNode("Button(\"b\") { }.opacity(0.5)")
    let plain = storedType(of: renderView(faded, context(.typed)))
    #expect(plain.hasPrefix("ModifiedContent<Button<") && plain.hasSuffix(", _OpacityEffect>"), "\(plain)")
    #expect(storedType(of: renderView(faded, decorated)) == "ModifiedContent<AnyView, _OpacityEffect>")
}

@MainActor
@Test("The test process lifts the typed chain budget before any test draws, while hosts keep the cap")
func testProcessesLiftTheChainBudget() {
    #expect(ProcessInfo.processInfo.environment["DUI_TYPED_CHAIN_LIMIT"] == String(testTypedChainLimit()))
    #expect(TypedChainBudget.limit == testTypedChainLimit())
    #expect(typedChainBudgetUnits == 10_500)
}

@MainActor
@Test("A typed modifier chain longer than the limit is cut by an erased slot")
func longTypedChainsAreCut() throws {
    let node = try rootNode("Text(\"a\")" + String(repeating: ".padding(1)", count: 40))
    let typed = storedType(of: renderView(node, context(.typed)))
    #expect(occurrences(of: "ModifiedContent<", in: typed) == maximumTypedModifierChain)
    #expect(typed.hasPrefix(String(repeating: "ModifiedContent<", count: maximumTypedModifierChain) + "AnyView, "))
}

@MainActor
@Test("Children of a generated container are a fixed group of slots up to ten, and indexed rows above ten or in the erased shape")
func childrenAboveTenFallBackToIndexedRows() throws {
    let text = try rootNode("Text(\"a\")")
    func branch(_ count: Int, _ shape: BridgeShape) -> String {
        chosenBranch(SlotChildren(nodes: Array(repeating: text, count: count), tokens: context(shape)).body)
    }
    #expect(branch(0, .typed) == "EmptyView")
    #expect(branch(1, .typed) == "NodeView")
    for count in 2...maximumFixedSlots {
        #expect(branch(count, .typed) == "TupleView<(\(Array(repeating: "NodeView", count: count).joined(separator: ", ")))>", "\(count) children")
    }
    for count in 0...maximumFixedSlots + 1 {
        #expect(branch(count, .erased) == "ChildViews", "\(count) children")
    }
    #expect(branch(maximumFixedSlots + 1, .typed) == "ChildViews")
    #expect(branch(40, .typed) == "ChildViews")
}

@MainActor
private func stackDepth(building node: ViewNode, _ shape: BridgeShape) -> UInt {
    var base = 0
    let top = withUnsafeMutablePointer(to: &base) { UInt(bitPattern: $0) }
    StackProbe.deepest = .max
    _ = renderView(node, context(shape))
    return top - min(top, StackProbe.deepest)
}

@MainActor
@Test("Building the longest modifier chain stays far inside a thread's stack in both shapes")
func longestChainStackDepth() throws {
    let longest = try rootNode("Text(\"a\")" + String(repeating: ".padding(1)", count: 127))
    let styled = try rootNode("Button(\"b\") { }" + String(repeating: ".buttonStyle(.bordered)", count: 127))
    let budget = 127 * maximumDebugStackPerModifier
    for node in [longest, styled] {
        let typed = stackDepth(building: node, .typed)
        let erased = stackDepth(building: node, .erased)
        print("stack depth for 127 modifiers: typed \(typed) bytes, erased \(erased) bytes")
        #expect(erased > 0 && erased < budget, "erased \(erased) bytes")
        #expect(typed < budget, "typed \(typed) bytes")
        #expect(typed > 0 && typed < erased + erased / 4, "typed \(typed) bytes against erased \(erased) bytes")
    }
}

private let maximumDebugStackPerNestedViewArgument: UInt = 1_000
private let maximumDebugStackPerModifier: UInt = 2_500
private let maximumDebugStackPerWrappedViewArgument: UInt = 2_000

private func nestedOverlays(_ depth: Int) -> String {
    (0..<depth).reduce("Text(\"x\")") { inner, _ in "Text(\"x\").overlay(\(inner))" }
}

private func wrappedOverlays(_ depth: Int) -> String {
    (0..<depth).reduce("Text(\"x\")") { inner, _ in "Text(\"x\").overlay(\(inner)).padding(1)" }
}

private func nestedSectionHeaders(_ depth: Int) -> String {
    "List { " + (0..<depth).reduce("Text(\"x\")") { inner, _ in "Section(header: \(inner)) { Text(\"r\") }" } + " }"
}

@MainActor
@Test("Nested view arguments stay within an absolute stack budget per level in both shapes", arguments: [
    ("nested overlays", nestedOverlays(93), 93, maximumDebugStackPerNestedViewArgument),
    ("overlays wrapped by a padding", wrappedOverlays(63), 63, maximumDebugStackPerWrappedViewArgument),
    ("section headers in a list", nestedSectionHeaders(92), 92, maximumDebugStackPerNestedViewArgument),
])
func nestedViewArgumentStackDepth(name: String, body: String, levels: Int, perLevel: UInt) throws {
    let node = try rootNode(body)
    for shape in [BridgeShape.typed, .erased] {
        let depth = stackDepth(building: node, shape)
        print("stack depth for \(levels) \(name), \(shape): \(depth) bytes, \(depth / UInt(levels)) per level")
        #expect(depth > 0 && depth < UInt(levels) * perLevel, "\(name), \(shape): \(depth) bytes")
    }
}

@MainActor
private func swappingModel(from first: ViewNode, to second: ViewNode) -> ProgramModel {
    ProgramModel(node: first, handle: { _ in second })
}

@MainActor
private func rootTypeChanges(from first: ViewNode, to second: ViewNode, _ shape: BridgeShape) async throws -> [String] {
    let model = swappingModel(from: first, to: second)
    let shown = LiveSnapshot(ProgramView(model: model, bridgeShape: shape))
    _ = shown.image()
    model.perform(0)
    try await waitForIdle(model)
    _ = shown.image()
    shown.finish()
    return model.slotRootTypeChanges
}

extension LiveWindowTests {
    @MainActor
    @Test("The debug counter sees a slot whose typed root changes type, which the erased shape hides")
    func slotRootTypeChangesAreCounted() async throws {
        let text = try rootNode("Text(\"a\").padding(1)")
        let image = try rootNode("Image(systemName: \"star\").padding(1)")
        let typed = try await rootTypeChanges(from: text, to: image, .typed)
        #expect(typed.count == 1, "\(typed)")
        let erased = try await rootTypeChanges(from: text, to: image, .erased)
        #expect(erased.isEmpty, "\(erased)")
        let same = try await rootTypeChanges(from: text, to: try rootNode("Text(\"b\").padding(2)"), .typed)
        #expect(same.isEmpty, "\(same)")
    }
}
#endif
