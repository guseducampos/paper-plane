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
private func context(_ shape: BridgeShape, ledger: TypedChainLedger? = nil) -> RenderContext {
    var context = RenderContext(design: DesignTokens(), owner: RenderOwner(), perform: { _ in }, write: { _, _ in })
    context.typedChainLedger = ledger
    context.erasesEachNode = shape == .erased
    context.typesChildren = shape == .typedChildren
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
    let ledger = TypedChainLedger(limit: .max)
    let known = try rootNode("Text(\"a\").padding(1).opacity(0.5)")
    _ = renderView(known, context(.typed, ledger: ledger))
    ledger.limit = ledger.spent
    let fresh = try rootNode("Text(\"a\").blur(radius: 1).opacity(0.25).padding(3)")
    #expect(storedType(of: renderView(fresh, context(.typed, ledger: ledger))) == "ModifiedContent<AnyView, _PaddingLayout>")
    #expect(storedType(of: renderView(known, context(.typed, ledger: ledger))) == "ModifiedContent<ModifiedContent<Text, _PaddingLayout>, _OpacityEffect>")
    #expect(ledger.refusedCount == 1)
    ledger.limit = .max
    #expect(storedType(of: renderView(fresh, context(.typed, ledger: ledger))) == "ModifiedContent<AnyView, _PaddingLayout>")
}

@MainActor
private func admittedSignatures(drawing bodies: [String]) throws -> (types: Set<String>, admitted: Int) {
    let ledger = TypedChainLedger(limit: .max)
    let nodes = try bodies.map(rootNode)
    let types = Set(nodes.map { storedType(of: renderView($0, context(.typed, ledger: ledger))) })
    return (types, ledger.count)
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
    #expect(ProcessInfo.processInfo.environment["PAPER_PLANE_TYPED_CHAIN_LIMIT"] == String(testTypedChainLimit()))
    #expect(TypedChainBudget.limit == testTypedChainLimit())
    #expect(typedChainBudgetUnits == 10_500)
}

private func wideRegion(_ rows: Int, _ columns: Int) -> String {
    "VStack { " + Array(repeating: "HStack { " + Array(repeating: "Text(\"a\")", count: columns).joined(separator: "; ") + " }", count: rows).joined(separator: "; ") + " }"
}

private func nestedStacks(_ depth: Int) -> String {
    (0..<depth).reduce("Text(\"x\")") { inner, _ in "VStack { Text(\"a\"); \(inner) }" }
}

@Test("Typed children are the default shape, PAPER_PLANE_TYPED_SLOTS selects the round 46 shape and PAPER_PLANE_ERASED_BRIDGE the erased one")
func bridgeShapeFromTheEnvironment() {
    #expect(BridgeShape.shape(in: [:]) == .typedChildren)
    #expect(BridgeShape.shape(in: ["PAPER_PLANE_TYPED_SLOTS": "1"]) == .typed)
    #expect(BridgeShape.shape(in: ["PAPER_PLANE_ERASED_BRIDGE": "1"]) == .erased)
    #expect(BridgeShape.shape(in: ["PAPER_PLANE_ERASED_BRIDGE": "1", "PAPER_PLANE_TYPED_SLOTS": "1"]) == .erased)
}

@MainActor
@Test("Typed children build a container's content as one typed group of nested tuples")
func typedChildrenBuildOneTypedGroup() throws {
    let node = try rootNode("VStack { Text(\"a\"); Text(\"b\").bold(); Image(systemName: \"star\") }.padding(1)")
    #expect(storedType(of: renderView(node, context(.typedChildren))) == "ModifiedContent<VStack<TupleView<(Text, TupleView<(Text, Image)>)>>, _PaddingLayout>")
    #expect(storedType(of: renderView(node, context(.typed))) == "ModifiedContent<VStack<SlotChildren>, _PaddingLayout>")
    let branched = try rootNode("VStack { Text(\"a\"); if Bool.random() { Text(\"b\") } }")
    #expect(storedType(of: renderView(branched, context(.typedChildren))) == "VStack<TupleView<(Text, ConditionalBranches)>>")
}

@MainActor
@Test("A region's signature tells its root container apart, so VStack and HStack of the same children are two")
func regionSignaturesIncludeTheRootContainer() throws {
    let ledger = TypedChainLedger(limit: .max)
    let vertical = try rootNode("VStack { Text(\"sig\"); Image(systemName: \"cloud.sun\") }")
    let horizontal = try rootNode("HStack { Text(\"sig\"); Image(systemName: \"cloud.sun\") }")
    _ = renderView(vertical, context(.typedChildren, ledger: ledger))
    _ = renderView(horizontal, context(.typedChildren, ledger: ledger))
    #expect(ledger.count == 2)
}

@MainActor
@Test("A region past the node cap, the depth cap, ten children or the budget falls back to slots")
func typedChildrenFallBackToSlots() throws {
    let wide = try rootNode(wideRegion(3, 5))
    #expect(storedType(of: renderView(wide, context(.typedChildren))) == "VStack<SlotChildren>", "\(3 + 3 * 5) nodes")
    let fitting = try rootNode(wideRegion(2, 7))
    #expect(storedType(of: renderView(fitting, context(.typedChildren))).hasPrefix("VStack<TupleView<(HStack<TupleView<"))
    let eleven = try rootNode("VStack { " + Array(repeating: "Text(\"a\")", count: 11).joined(separator: "; ") + " }")
    #expect(storedType(of: renderView(eleven, context(.typedChildren))) == "VStack<SlotChildren>")
    let deep = storedType(of: renderView(try rootNode(nestedStacks(6)), context(.typedChildren)))
    #expect(occurrences(of: "VStack<", in: deep) == maximumTypedRegionDepth + 1, "\(deep)")
    #expect(deep.contains("VStack<SlotChildren>"))
    #expect(deep.contains("SlotChildren"))
    let closed = TypedChainLedger(limit: 0)
    let fresh = try rootNode("VStack { Text(\"q\").italic(); Image(systemName: \"moon\"); Divider() }")
    #expect(storedType(of: renderView(fresh, context(.typedChildren, ledger: closed))) == "VStack<SlotChildren>")
}

@MainActor
@Test("Once its refusal record is full, a ledger refuses every new signature, so nothing refused is admitted later")
func fullRefusalRecordsCloseTheLedger() throws {
    let ledger = TypedChainLedger(limit: 0)
    for index in 0..<maximumRecordedChainRefusals {
        _ = ledger.admits(TypedChainSignature(leaf: ObjectIdentifier(Int.self), modifiers: UInt64(index)), levels: 1)
    }
    #expect(ledger.refusedCount == maximumRecordedChainRefusals)
    let late = TypedChainSignature(leaf: ObjectIdentifier(Int.self), modifiers: UInt64(maximumRecordedChainRefusals))
    #expect(!ledger.admits(late, levels: 1))
    ledger.limit = .max
    #expect(!ledger.admits(late, levels: 1))
    #expect(ledger.refusedCount == maximumRecordedChainRefusals)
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

@MainActor
private final class EventLog {
    var actions: [Int] = []
}

@MainActor
private func committedField(_ action: Int) throws -> ViewNode {
    guard case .compiled(let compiled) = compileProgram(source: """
    import SwiftUI

    struct ContentView: View {
        @State private var name = ""

        var body: some View {
            VStack {
                Text("Name")
                TextField("t", text: $name)
            }
        }
    }
    """), case .rendered(let stack) = evaluateRootView(compiled).outcome, let content = typedContentArgument(stack) else {
        throw TypedBridgeTestFailure.rejected("committed field")
    }
    let children = stack.views(content)
    let field = children[1]
    let binding = try #require(field.arguments.indices.first { field.argumentValue($0)?.bindingID != nil })
    let committed = ViewNode(api: computedBindingAPI, arguments: [.view(field), .action(action), .int(binding), .bool(false)])
    var arguments = stack.arguments
    arguments[content] = .views([children[0], committed])
    return ViewNode(api: stack.api, arguments: arguments)
}

extension LiveWindowTests {
    @MainActor
    @Test("A computed binding inside a typed region runs its new commit action after the action changes while the field does not")
    func changedCommitActionsReachLazySlots() async throws {
        let first = try committedField(70_001)
        let second = try committedField(70_002)
        let log = EventLog()
        var swapped = false
        let model = ProgramModel(node: first, handle: { events in
            for case .bindingCommit(let action) in events { log.actions.append(action) }
            swapped = true
            return second
        })
        var located: ((InteractionStep) -> CGRect?)?
        let shown = LiveSnapshot(ProgramView(model: model, bridgeShape: .typedChildren)) { step, _ in located?(step) }
        located = { _ in shown.textFieldFrames().first }
        model.perform(0)
        try await waitForIdle(model)
        #expect(swapped)
        log.actions = []
        #expect(shown.perform(.type(0, text: "z")))
        try await waitForIdle(model)
        shown.finish()
        #expect(log.actions.contains(70_002), "\(log.actions)")
        #expect(!log.actions.contains(70_001), "\(log.actions)")
    }

    @MainActor
    @Test("A region the budget refused stays refused after the host raises the limit, so the slot's root type never changes")
    func refusedRegionsStayRefused() async throws {
        let first = try rootNode("VStack { Text(\"refused 1\"); Image(systemName: \"tortoise\"); Text(\"r\").italic() }")
        let second = try rootNode("VStack { Text(\"refused 2\"); Image(systemName: \"tortoise\"); Text(\"s\").italic() }")
        let ledger = TypedChainLedger(limit: 0)
        let model = swappingModel(from: first, to: second)
        let shown = LiveSnapshot(ProgramView(model: model, bridgeShape: .typedChildren, typedChainLedger: ledger))
        _ = shown.image()
        #expect(ledger.refusedCount > 0)
        ledger.limit = .max
        model.perform(0)
        try await waitForIdle(model)
        _ = shown.image()
        shown.finish()
        #expect(model.slotRootTypeChanges.isEmpty, "\(model.slotRootTypeChanges)")
    }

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
