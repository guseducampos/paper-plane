import EngineBytecode
import EngineVM
import Foundation
import SwiftUI

public enum BridgeShape: Sendable, Equatable {
    case typed
    case erased
    case typedChildren

    public static let processDefault: BridgeShape = shape(in: ProcessInfo.processInfo.environment)

    static func shape(in environment: [String: String]) -> BridgeShape {
        if environment["PAPER_PLANE_ERASED_BRIDGE"] == "1" { return .erased }
        if environment["PAPER_PLANE_TYPED_SLOTS"] == "1" { return .typed }
        return .typedChildren
    }
}

let maximumTypedRegionNodes = 16
let maximumTypedRegionDepth = 4

extension RenderContext {
    var outsideTypedRegion: RenderContext {
        guard typedRegionLevel != 0 else { return self }
        var outside = self
        outside.typedRegionLevel = 0
        return outside
    }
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
        mix(typeVariant(node))
    }

    private func mix(_ value: Int) {
        modifiers = (modifiers ^ UInt64(bitPattern: Int64(value))) &* 1_099_511_628_211
    }

    @MainActor
    func keepsTypes(above leaf: Any.Type) -> Bool {
        if let isTyped { return isTyped }
        let decided = !tokens.erasesEachNode && (tokens.typedChainLedger ?? .shared).admits(TypedChainSignature(leaf: ObjectIdentifier(leaf), modifiers: modifiers), levels: levels)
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
    ProcessInfo.processInfo.environment["PAPER_PLANE_TYPED_CHAIN_LIMIT"].flatMap(Int.init) ?? typedChainBudgetUnits
}

let maximumRecordedChainRefusals = 4096

@MainActor
public final class TypedChainLedger {
    public static let shared = TypedChainLedger(limit: defaultTypedChainLimit())

    public var limit: Int
    private var admitted = Set<TypedChainSignature>()
    private var refused = Set<TypedChainSignature>()
    private var isClosed = false
    public private(set) var spent = 0

    public init(limit: Int) {
        self.limit = limit
    }

    public var count: Int { admitted.count }
    public var refusedCount: Int { refused.count }

    func admits(_ signature: TypedChainSignature, levels: Int) -> Bool {
        if admitted.contains(signature) { return true }
        if isClosed || refused.contains(signature) { return false }
        let cost = typedChainBaseCost + levels
        guard spent + cost <= limit else {
            refuse(signature)
            return false
        }
        admitted.insert(signature)
        spent += cost
        return true
    }

    private func refuse(_ signature: TypedChainSignature) {
        guard refused.count < maximumRecordedChainRefusals else {
            isClosed = true
            return
        }
        refused.insert(signature)
    }
}

@MainActor
public enum TypedChainBudget {
    public static var limit: Int {
        get { TypedChainLedger.shared.limit }
        set { TypedChainLedger.shared.limit = newValue }
    }

    public static var spent: Int { TypedChainLedger.shared.spent }
    public static var count: Int { TypedChainLedger.shared.count }
    public static var refusedCount: Int { TypedChainLedger.shared.refusedCount }
    public static var maximumRegionNodes: Int { maximumTypedRegionNodes }
}

struct ErasingSink: ViewSink {
    var chainDepth: Int { 0 }
    var chainTokens: ChainTokens? { nil }

    func take<V: View>(_ view: V) -> AnyView {
        StackProbe.noteIfRecording()
        return AnyView(view)
    }

    func takeErased(_ view: AnyView) -> AnyView {
        StackProbe.noteIfRecording()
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
        guard chain.keepsTypes(above: V.self) else { return takeRefused(base) }
        return applyModifier(base, node, chain.tokens, next)
    }

    @MainActor @inline(never) @_semantics("optimize.sil.specialize.generic.never")
    private func takeRefused<V: View>(_ base: V) -> Next.Result {
        applyModifier(AnyView(base), node, chain.tokens, next)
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
    EagerBuild.depth += 1
    defer { EagerBuild.depth -= 1 }
    if tokens.typesChildren, typedContentArgument(node) != nil {
        return buildContainer(node, tokens, sink)
    }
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
    StackProbe.noteIfRecording()
    guard tokens.typedRegionLevel == 0, EagerBuild.depth < maximumEagerBuildDepth else { return renderViewOutsideRegion(node, tokens) }
    EagerBuild.depth += 1
    defer { EagerBuild.depth -= 1 }
    return erasedModifier(node, tokens) ?? build(node, tokens, ErasingSink())
}

@MainActor
func renderSlot<S: ViewSink>(_ node: ViewNode, _ tokens: RenderContext, _ sink: S) -> S.Result {
    let tokens = tokens.outsideTypedRegion
    if let erased = erasedModifier(node, tokens) { return sink.takeErased(erased) }
    return build(node, tokens, sink)
}

let maximumEagerBuildDepth = 64
let maximumRegionStartDepth = 16

enum EagerBuild {
    nonisolated(unsafe) static var depth = 0
}

@MainActor @inline(never)
private func renderViewOutsideRegion(_ node: ViewNode, _ tokens: RenderContext) -> AnyView {
    AnyView(NodeView(node: node, tokens: tokens.outsideTypedRegion))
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
    case lazyRowsViewAPI: return sink.take(LazyRowsView(node: node, tokens: tokens))
    case colorViewAPI: return sink.take(valueArgument_Color(node.argumentValue(0), tokens) ?? Color.clear)
    default: return sink.takeErased(specialView(node, tokens))
    }
}

enum TypedRegionMarker {}

struct TypedRegionPlan {
    var signature: UInt64 = 14_695_981_039_346_656_037
    var cost = 1
    var nodes = 0

    mutating func mix(_ value: Int) {
        signature = (signature ^ UInt64(bitPattern: Int64(value))) &* 1_099_511_628_211
    }

    @MainActor
    mutating func mixNode(_ node: ViewNode) {
        mix(node.api)
        mix(typeVariant(node))
        mix(node.controlIdentity == nil ? 0 : 1)
    }
}

let slotContainerMarker = -2

enum StackProbe {
    nonisolated(unsafe) static var isRecording = false
    nonisolated(unsafe) static var deepest = UInt.max

    @inline(__always)
    static func noteIfRecording() {
        guard isRecording else { return }
        note()
    }

    @inline(never)
    static func note() {
        var marker = 0
        withUnsafeMutablePointer(to: &marker) { deepest = min(deepest, UInt(bitPattern: $0)) }
    }
}

@MainActor
func typedChildTokens(_ node: ViewNode, _ children: [ViewNode], _ tokens: RenderContext) -> RenderContext? {
    guard children.count <= maximumFixedSlots, tokens.typedRegionLevel < maximumTypedRegionDepth else { return nil }
    if tokens.typedRegionLevel == 0 {
        guard EagerBuild.depth <= maximumRegionStartDepth else { return nil }
        var plan = TypedRegionPlan()
        plan.mix(tokens.decorateControl == nil ? 0 : 1)
        plan.mixNode(node)
        plan.mix(children.count)
        plan.cost += children.count
        for child in children {
            guard planTypedRegion(child, tokens, level: 1, &plan) else { return nil }
        }
        let signature = TypedChainSignature(leaf: ObjectIdentifier(TypedRegionMarker.self), modifiers: plan.signature)
        guard (tokens.typedChainLedger ?? .shared).admits(signature, levels: plan.cost) else { return nil }
    }
    var inside = tokens
    inside.typedRegionLevel += 1
    return inside
}

@MainActor
private func planTypedRegion(_ node: ViewNode, _ tokens: RenderContext, level: Int, _ plan: inout TypedRegionPlan) -> Bool {
    plan.nodes += 1
    guard plan.nodes <= maximumTypedRegionNodes else { return false }
    plan.mixNode(node)
    if let content = typedContentArgument(node) {
        let children = node.views(content)
        guard children.count <= maximumFixedSlots, level < maximumTypedRegionDepth else {
            plan.mix(slotContainerMarker)
            plan.cost += 1
            return true
        }
        plan.mix(children.count)
        plan.cost += children.count + 1
        return children.allSatisfy { planTypedRegion($0, tokens, level: level + 1, &plan) }
    }
    switch chainStep(node, tokens) {
    case .chain, .receiverOnly:
        return planTypedRegion(node.view(0), tokens, level: level, &plan)
    default:
        plan.cost += 1
        return true
    }
}

@MainActor @inline(never) @_semantics("optimize.sil.specialize.generic.never")
func buildContainer<S: ViewSink>(_ node: ViewNode, _ tokens: RenderContext, _ sink: S) -> S.Result {
    guard let content = typedContentArgument(node), let inside = typedChildTokens(node, node.views(content), tokens) else {
        return buildLeaf(node, tokens, sink)
    }
    let box = RegionTokens(outside: tokens, inside: inside)
    return typedChildren(node.views(content)[...], box, ContainerSink(node: node, box: box, next: sink))
}

@MainActor @_semantics("optimize.sil.specialize.generic.never")
func typedChildren<S: ViewSink>(_ nodes: ArraySlice<ViewNode>, _ box: RegionTokens, _ sink: S) -> S.Result {
    guard let first = nodes.first else { return sink.take(EmptyView()) }
    guard nodes.count > 1 else { return build(first, box.inside, sink) }
    return build(first, box.inside, HeadSink(rest: nodes.dropFirst(), box: box, next: sink))
}

final class RegionTokens {
    let outside: RenderContext
    let inside: RenderContext

    init(outside: RenderContext, inside: RenderContext) {
        self.outside = outside
        self.inside = inside
    }
}

struct ContainerSink<Next: ViewSink>: ViewSink {
    let node: ViewNode
    let box: RegionTokens
    let next: Next

    var chainDepth: Int { 0 }
    var chainTokens: ChainTokens? { nil }

    @MainActor @inline(never) @_semantics("optimize.sil.specialize.generic.never")
    func take<V: View>(_ content: V) -> Next.Result {
        applyContainer(content, node, box.outside, next)
    }

    @MainActor @inline(never) @_semantics("optimize.sil.specialize.generic.never")
    func takeErased(_ content: AnyView) -> Next.Result {
        applyContainer(content, node, box.outside, next)
    }
}

struct HeadSink<Next: ViewSink>: ViewSink {
    let rest: ArraySlice<ViewNode>
    let box: RegionTokens
    let next: Next

    var chainDepth: Int { 0 }
    var chainTokens: ChainTokens? { nil }

    @MainActor @inline(never) @_semantics("optimize.sil.specialize.generic.never")
    func take<V: View>(_ head: V) -> Next.Result {
        typedChildren(rest, box, TailSink(head: head, next: next))
    }

    @MainActor @inline(never) @_semantics("optimize.sil.specialize.generic.never")
    func takeErased(_ head: AnyView) -> Next.Result {
        typedChildren(rest, box, TailSink(head: head, next: next))
    }
}

struct TailSink<Head: View, Next: ViewSink>: ViewSink {
    let head: Head
    let next: Next

    var chainDepth: Int { 0 }
    var chainTokens: ChainTokens? { nil }

    @MainActor @inline(never) @_semantics("optimize.sil.specialize.generic.never")
    func take<V: View>(_ tail: V) -> Next.Result {
        next.take(TupleView((head, tail)))
    }

    @MainActor @inline(never) @_semantics("optimize.sil.specialize.generic.never")
    func takeErased(_ tail: AnyView) -> Next.Result {
        next.take(TupleView((head, tail)))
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
        StackProbe.noteIfRecording()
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
