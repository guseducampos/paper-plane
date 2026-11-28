import EngineBytecode
import EngineVM
import Foundation
import SwiftUI

public enum BridgeShape: Sendable, Equatable {
    case typed
    case erased

    public static let processDefault: BridgeShape = ProcessInfo.processInfo.environment["DUI_ERASED_BRIDGE"] == "1" ? .erased : .typed
}

let maximumTypedModifierChain = 16
let maximumFixedSlots = 10

protocol ViewSink {
    associatedtype Result
    var chainDepth: Int { get }
    var chainTokens: ChainTokens? { get }
    @MainActor func take<V: View>(_ view: V) -> Result
    @MainActor func takeErased(_ view: AnyView) -> Result
}

final class ChainTokens {
    let tokens: RenderContext
    private var modifiers: UInt64 = 14_695_981_039_346_656_037
    private var levels = 0
    private var isTyped: Bool?

    init(_ tokens: RenderContext) {
        self.tokens = tokens
        if tokens.decorateControl != nil {
            mix(-1)
        }
    }

    @MainActor
    func add(_ node: ViewNode) {
        levels += 1
        mix(node.api)
        mix(modifierTypeVariant(node))
    }

    private func mix(_ value: Int) {
        modifiers = (modifiers ^ UInt64(bitPattern: Int64(value))) &* 1_099_511_628_211
    }

    @MainActor
    func keepsTypes(above leaf: Any.Type) -> Bool {
        if let isTyped { return isTyped }
        let decided = !tokens.erasesEachNode && TypedChainBudget.admits(TypedChainSignature(leaf: ObjectIdentifier(leaf), modifiers: modifiers), levels: levels)
        isTyped = decided
        return decided
    }
}

struct TypedChainSignature: Hashable {
    let leaf: ObjectIdentifier
    let modifiers: UInt64
}

let typedChainBudgetUnits = 10_500
let typedChainBaseCost = 1

private func defaultTypedChainLimit() -> Int {
    ProcessInfo.processInfo.environment["DUI_TYPED_CHAIN_LIMIT"].flatMap(Int.init) ?? typedChainBudgetUnits
}

@MainActor
public enum TypedChainBudget {
    public internal(set) static var limit = defaultTypedChainLimit()
    private static var admitted = Set<TypedChainSignature>()

    public private(set) static var spent = 0

    public static var count: Int { admitted.count }

    static func admits(_ signature: TypedChainSignature, levels: Int) -> Bool {
        if admitted.contains(signature) { return true }
        let cost = typedChainBaseCost + levels
        guard spent + cost <= limit else { return false }
        admitted.insert(signature)
        spent += cost
        return true
    }
}

struct ErasingSink: ViewSink {
    var chainDepth: Int { 0 }
    var chainTokens: ChainTokens? { nil }

    func take<V: View>(_ view: V) -> AnyView {
        #if DEBUG
        StackProbe.note()
        #endif
        return AnyView(view)
    }

    func takeErased(_ view: AnyView) -> AnyView {
        #if DEBUG
        StackProbe.note()
        #endif
        return view
    }
}

struct ModifierSink<Next: ViewSink>: ViewSink {
    let node: ViewNode
    let chain: ChainTokens
    let next: Next
    let chainDepth: Int

    @MainActor
    init(node: ViewNode, tokens: RenderContext, next: Next) {
        self.node = node
        chain = next.chainTokens ?? ChainTokens(tokens)
        chain.add(node)
        self.next = next
        chainDepth = next.chainDepth + 1
    }

    var chainTokens: ChainTokens? { chain }

    @MainActor @inline(never) @_semantics("optimize.sil.specialize.generic.never")
    func take<V: View>(_ base: V) -> Next.Result {
        guard chain.keepsTypes(above: V.self) else { return applyModifier(AnyView(base), node, chain.tokens, next) }
        return applyModifier(base, node, chain.tokens, next)
    }

    @MainActor @inline(never) @_semantics("optimize.sil.specialize.generic.never")
    func takeErased(_ base: AnyView) -> Next.Result {
        applyModifier(base, node, chain.tokens, next)
    }
}

enum ChainStep {
    case chain
    case erased
    case receiverOnly
    case unavailable
    case leaf
}

@MainActor @_semantics("optimize.sil.specialize.generic.never")
func build<S: ViewSink>(_ node: ViewNode, _ tokens: RenderContext, _ sink: S) -> S.Result {
    switch chainStep(node, tokens) {
    case .chain: return chained(node, tokens, sink)
    case .erased: return sink.takeErased(erasedModifier(node, tokens) ?? unbridgedModifier(node))
    case .receiverOnly: return build(node.view(0), tokens, sink)
    case .unavailable: return sink.take(EmptyView())
    case .leaf: return buildLeaf(node, tokens, sink)
    }
}

@MainActor @inline(__always)
func chained<S: ViewSink>(_ node: ViewNode, _ tokens: RenderContext, _ sink: S) -> S.Result {
    guard sink.chainDepth < maximumTypedModifierChain else { return sink.takeErased(renderView(node, tokens)) }
    return build(node.view(0), tokens, ModifierSink(node: node, tokens: tokens, next: sink))
}

@MainActor @inline(never)
func renderView(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    erasedModifier(node, tokens) ?? build(node, tokens, ErasingSink())
}

@MainActor @inline(never)
func unbridgedModifier(_ node: ViewNode) -> AnyView {
    AnyView(Text(verbatim: "unbridged modifier \(node.api)").foregroundStyle(Color.red))
}

@MainActor @inline(never) @_semantics("optimize.sil.specialize.generic.never")
func specialBuild<S: ViewSink>(_ node: ViewNode, _ tokens: RenderContext, _ sink: S) -> S.Result {
    guard !tokens.erasesEachNode else { return sink.takeErased(specialView(node, tokens)) }
    switch node.api {
    case conditionalViewAPI: return sink.take(ConditionalBranches(node: node, tokens: tokens))
    case forEachViewAPI: return sink.take(ForEachRows(node: node, tokens: tokens))
    case colorViewAPI: return sink.take(valueArgument_Color(node.argumentValue(0), tokens) ?? Color.clear)
    default: return sink.takeErased(specialView(node, tokens))
    }
}

struct ConditionalBranches: View {
    let node: ViewNode
    let tokens: RenderContext

    var body: some View {
        if node.int(0) == 0 {
            SlotChildren(nodes: node.views(1), tokens: tokens)
        } else {
            SlotChildren(nodes: node.views(1), tokens: tokens)
        }
    }
}

struct ForEachRows: View {
    let node: ViewNode
    let tokens: RenderContext

    var body: some View {
        ForEach(node.views(0), id: \.elementID) { row in
            SlotChildren(nodes: row.views(1), tokens: tokens)
        }
    }
}

struct SlotChildren: View {
    let nodes: [ViewNode]
    let tokens: RenderContext

    var body: some View {
        switch tokens.erasesEachNode ? Int.max : nodes.count {
        case 0:
            EmptyView()
        case 1:
            NodeView(node: nodes[0], tokens: tokens)
        case 2:
            NodeView(node: nodes[0], tokens: tokens)
            NodeView(node: nodes[1], tokens: tokens)
        case 3:
            NodeView(node: nodes[0], tokens: tokens)
            NodeView(node: nodes[1], tokens: tokens)
            NodeView(node: nodes[2], tokens: tokens)
        case 4:
            NodeView(node: nodes[0], tokens: tokens)
            NodeView(node: nodes[1], tokens: tokens)
            NodeView(node: nodes[2], tokens: tokens)
            NodeView(node: nodes[3], tokens: tokens)
        case 5:
            NodeView(node: nodes[0], tokens: tokens)
            NodeView(node: nodes[1], tokens: tokens)
            NodeView(node: nodes[2], tokens: tokens)
            NodeView(node: nodes[3], tokens: tokens)
            NodeView(node: nodes[4], tokens: tokens)
        case 6:
            NodeView(node: nodes[0], tokens: tokens)
            NodeView(node: nodes[1], tokens: tokens)
            NodeView(node: nodes[2], tokens: tokens)
            NodeView(node: nodes[3], tokens: tokens)
            NodeView(node: nodes[4], tokens: tokens)
            NodeView(node: nodes[5], tokens: tokens)
        case 7:
            NodeView(node: nodes[0], tokens: tokens)
            NodeView(node: nodes[1], tokens: tokens)
            NodeView(node: nodes[2], tokens: tokens)
            NodeView(node: nodes[3], tokens: tokens)
            NodeView(node: nodes[4], tokens: tokens)
            NodeView(node: nodes[5], tokens: tokens)
            NodeView(node: nodes[6], tokens: tokens)
        case 8:
            NodeView(node: nodes[0], tokens: tokens)
            NodeView(node: nodes[1], tokens: tokens)
            NodeView(node: nodes[2], tokens: tokens)
            NodeView(node: nodes[3], tokens: tokens)
            NodeView(node: nodes[4], tokens: tokens)
            NodeView(node: nodes[5], tokens: tokens)
            NodeView(node: nodes[6], tokens: tokens)
            NodeView(node: nodes[7], tokens: tokens)
        case 9:
            NodeView(node: nodes[0], tokens: tokens)
            NodeView(node: nodes[1], tokens: tokens)
            NodeView(node: nodes[2], tokens: tokens)
            NodeView(node: nodes[3], tokens: tokens)
            NodeView(node: nodes[4], tokens: tokens)
            NodeView(node: nodes[5], tokens: tokens)
            NodeView(node: nodes[6], tokens: tokens)
            NodeView(node: nodes[7], tokens: tokens)
            NodeView(node: nodes[8], tokens: tokens)
        case maximumFixedSlots:
            NodeView(node: nodes[0], tokens: tokens)
            NodeView(node: nodes[1], tokens: tokens)
            NodeView(node: nodes[2], tokens: tokens)
            NodeView(node: nodes[3], tokens: tokens)
            NodeView(node: nodes[4], tokens: tokens)
            NodeView(node: nodes[5], tokens: tokens)
            NodeView(node: nodes[6], tokens: tokens)
            NodeView(node: nodes[7], tokens: tokens)
            NodeView(node: nodes[8], tokens: tokens)
            NodeView(node: nodes[9], tokens: tokens)
        default:
            ChildViews(nodes: nodes, tokens: tokens)
        }
    }
}

#if DEBUG
enum StackProbe {
    nonisolated(unsafe) static var deepest = UInt.max

    @inline(never)
    static func note() {
        var marker = 0
        withUnsafeMutablePointer(to: &marker) { deepest = min(deepest, UInt(bitPattern: $0)) }
    }
}

final class SlotRootTypeRecord: ObservableObject {
    var lastType: Any.Type?
}

struct SlotRootRecordingSink: ViewSink {
    let record: SlotRootTypeRecord
    let tokens: RenderContext

    var chainDepth: Int { 0 }
    var chainTokens: ChainTokens? { nil }

    @MainActor
    func take<V: View>(_ view: V) -> AnyView {
        note(V.self)
        return AnyView(view)
    }

    @MainActor
    func takeErased(_ view: AnyView) -> AnyView {
        note(AnyView.self)
        return view
    }

    @MainActor
    private func note(_ type: Any.Type) {
        StackProbe.note()
        defer { record.lastType = type }
        guard let last = record.lastType, ObjectIdentifier(last) != ObjectIdentifier(type) else { return }
        SlotRootTypeChanges.note("\(String(describing: last)) became \(String(describing: type))", owner: tokens.owner)
    }
}

@MainActor
public enum SlotRootTypeChanges {
    public private(set) static var total = 0

    static func note(_ change: String, owner: AnyObject) {
        total += 1
        (owner as? ProgramModel)?.noteSlotRootTypeChange(change)
    }
}
#endif
