import EngineBytecode
import EngineVM
import Observation
import SwiftUI

private let lazyLowerArgument = 0
private let lazyCountArgument = 1
private let lazyKindArgument = 2
private let lazySiteArgument = 3
private let lazyKeysArgument = 4
private let lazyRowsArgument = 5
private let lazyListRowArgument = 6
private let lazyCaptureVersionArgument = 7
private let rowIndexArgument = 3
private let rowGenerationArgument = 4

struct LazyRowReference {
    let index: Int
    let key: LazyRowKey
    let elementID: ElementID
}

struct LazyRowReferences: RandomAccessCollection {
    let lower: Int
    let count: Int
    let kind: Int
    let numbers: [Int]?
    let texts: [String]?

    init(_ node: ViewNode) {
        lower = node.int(lazyLowerArgument) ?? 0
        kind = node.int(lazyKindArgument) ?? 0
        numbers = node.integers(lazyKeysArgument)
        texts = node.texts(lazyKeysArgument)
        count = texts?.count ?? numbers?.count ?? Swift.max(node.int(lazyCountArgument) ?? 0, 0)
    }

    var startIndex: Int { 0 }
    var endIndex: Int { count }

    subscript(position: Int) -> LazyRowReference {
        if let texts {
            let text = texts[position]
            return LazyRowReference(index: position, key: .text(text), elementID: .text(text, kind: kind))
        }
        let number = numbers?[position] ?? lower &+ position
        return LazyRowReference(index: position, key: .number(number), elementID: .number(number, kind: kind))
    }
}

@MainActor @Observable
final class LazyRowRetry {
    private(set) var epoch = 0
    @ObservationIgnored private(set) var isScheduled = false

    func bump() {
        epoch += 1
    }

    func bumpNextTurn() {
        guard !isScheduled else { return }
        isScheduled = true
        DispatchQueue.main.async { [weak self] in
            self?.isScheduled = false
            self?.bump()
        }
    }
}

let unmeasuredLazyRowSide: CGFloat = 1000

final class LazyRowSizes: ObservableObject, @unchecked Sendable {
    private var placed: CGSize?
    private var measured: CGSize?

    var last: CGSize? {
        placed ?? measured
    }

    func recordMeasured(_ size: CGSize) {
        guard size.isRecordable else { return }
        measured = size
    }

    func recordPlaced(_ size: CGSize) {
        guard size.isRecordable else { return }
        placed = size
    }
}

private extension CGSize {
    var isRecordable: Bool {
        width.isFinite && height.isFinite && width >= 0 && height >= 0
    }
}

struct LazyRowSizeRecorder: Layout {
    let sizes: LazyRowSizes
    var records = true

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard let row = subviews.first else { return .zero }
        let size = row.sizeThatFits(proposal)
        if records {
            sizes.recordMeasured(size)
        }
        return size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        if records {
            sizes.recordPlaced(bounds.size)
        }
        subviews.first?.place(at: bounds.origin, proposal: ProposedViewSize(bounds.size))
    }

    func explicitAlignment(of guide: HorizontalAlignment, in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGFloat? {
        subviews.first?.dimensions(in: proposal)[explicit: guide]
    }

    func explicitAlignment(of guide: VerticalAlignment, in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGFloat? {
        subviews.first?.dimensions(in: proposal)[explicit: guide]
    }

    func spacing(subviews: Subviews, cache: inout ()) -> ViewSpacing {
        subviews.first?.spacing ?? ViewSpacing()
    }
}

@MainActor @Observable
final class LazyRowDelivery {
    private(set) var version = 0
    @ObservationIgnored private var bumps = 0

    func bump() {
        bumps &+= 1
        version = bumps
    }
}

final class RowLease: ObservableObject, @unchecked Sendable {
    private(set) var site: Int
    private(set) var key: LazyRowKey
    private(set) var generation = 0
    private var owner: Int?
    private var holder = LazyRowHolder()
    private var release: (@MainActor (Int, LazyRowKey, Int, LazyRowHolder) -> Void)?
    var cached: (node: ViewNode, batch: Int)?
    let delivery: LazyRowDelivery
    var index: Int
    var shown: ViewNode?

    @MainActor
    init(site: Int, reference: LazyRowReference, handlers: LazyRowHandlers?) {
        self.site = site
        key = reference.key
        index = reference.index
        delivery = LazyRowDelivery()
        take(site: site, reference: reference, handlers: handlers)
    }

    @MainActor
    func renewIfNeeded(site: Int, reference: LazyRowReference, handlers: LazyRowHandlers?) {
        index = reference.index
        guard handlers?.owner != owner || site != self.site || reference.key != key else { return }
        holder.markGone()
        release?(self.site, key, generation, holder)
        take(site: site, reference: reference, handlers: handlers)
    }

    func belongs(to session: Int?) -> Bool {
        owner == session
    }

    @MainActor
    func accepts(_ row: ViewNode) -> Bool {
        guard let generation = row.int(rowGenerationArgument) else { return false }
        return generation == 0 || generation == self.generation
    }

    @MainActor
    func offer(_ row: ViewNode, announcing: Bool) -> Bool {
        guard accepts(row) else { return false }
        guard row != shown else {
            shown = row
            return false
        }
        if announcing {
            delivery.bump()
        }
        shown = row
        return true
    }

    @MainActor
    private func take(site: Int, reference: LazyRowReference, handlers: LazyRowHandlers?) {
        self.site = site
        key = reference.key
        owner = handlers?.owner
        holder = LazyRowHolder()
        generation = handlers?.lease(site, reference.key, reference.index, holder) ?? 0
        release = handlers?.release
        cached = nil
        shown = nil
    }

    deinit {
        holder.markGone()
        guard let release else { return }
        let site = site
        let key = key
        let generation = generation
        let holder = holder
        Task { @MainActor in
            release(site, key, generation, holder)
        }
    }
}

@MainActor @Observable
final class LazyRowSiteRows {
    private(set) var revision = 0
    @ObservationIgnored private(set) var rows: [ViewNode] = []
    @ObservationIgnored private var revisions = 0

    func replace(_ rows: [ViewNode], announcing: Bool) {
        self.rows = rows
        guard announcing else { return }
        revisions &+= 1
        revision = revisions
    }

    var observedRows: [ViewNode] {
        _ = revision
        return rows
    }
}

private struct WeakRowStore {
    weak var store: LazyRowStore?
}

@MainActor
final class LazyRowDeliveries {
    private var sites: [Int: LazyRowSiteRows] = [:]
    private var stores: [Int: [WeakRowStore]] = [:]
    private var displayed: ViewNode?
    let owner: Int?
    private(set) var rowRevisions = LazyRowRevisions()

    init(owner: Int?) {
        self.owner = owner
    }

    var siteCount: Int { sites.count }
    var storeEntryCount: Int { stores.values.reduce(0) { $0 + $1.count } }

    func attach(_ store: LazyRowStore, site: Int) -> [ViewNode]? {
        if store.deliveries !== self {
            store.deliveries?.detach(store)
            store.deliveries = self
        }
        guard let delivered = sites[site] else { return nil }
        var attached = stores[site] ?? []
        if !attached.contains(where: { $0.store === store }) {
            attached.removeAll { $0.store == nil }
            attached.append(WeakRowStore(store: store))
            stores[site] = attached
        }
        return delivered.observedRows
    }

    private func detach(_ store: LazyRowStore) {
        for (site, attached) in stores {
            stores[site] = attached.filter { $0.store != nil && $0.store !== store }
        }
    }

    func display(_ tree: ViewNode, inAPass: Bool = false) -> ViewNode {
        var found: [Int: [ViewNode]] = [:]
        let (stripped, changed) = Self.withoutLazyRows(tree, collecting: &found)
        guard changed || !sites.isEmpty else {
            displayed = stripped
            return stripped
        }
        deliver(found, inAPass: inAPass)
        let shown = displayed.map { stripped.sharingUnchangedParts(of: $0).node } ?? stripped
        displayed = shown
        return shown
    }

    private func deliver(_ found: [Int: [ViewNode]], inAPass: Bool) {
        for (site, rows) in found {
            let delivered = sites[site] ?? LazyRowSiteRows()
            sites[site] = delivered
            guard rows != delivered.rows else { continue }
            var changedRows: Set<Int> = []
            var leasedRows: Set<Int> = []
            for attached in stores[site] ?? [] where attached.store?.deliveries === self {
                changedRows.formUnion(attached.store?.receive(rows, owner: owner, announcing: !inAPass) ?? [])
                leasedRows.formUnion(attached.store?.leasedIndices ?? [])
            }
            delivered.replace(rows, announcing: !inAPass)
            guard inAPass else { continue }
            rowRevisions.advance(site: site, rows: changedRows, keeping: leasedRows)
        }
        if sites.count != found.count {
            sites = sites.filter { found[$0.key] != nil }
            stores = stores.filter { found[$0.key] != nil }
            rowRevisions.keep(sites: sites.keys)
        }
    }

    private static func withoutLazyRows(_ node: ViewNode, collecting found: inout [Int: [ViewNode]]) -> (node: ViewNode, changed: Bool) {
        if node.api == lazyRowsViewAPI, let site = node.int(lazySiteArgument), node.arguments.indices.contains(lazyRowsArgument) {
            found[site] = node.views(lazyRowsArgument)
            var arguments = node.arguments
            arguments[lazyRowsArgument] = .views([])
            return (ViewNode(api: node.api, arguments: arguments), true)
        }
        var replaced: [ViewArgument?]?
        for index in node.arguments.indices {
            guard let argument = withoutLazyRows(node.arguments[index], collecting: &found) else { continue }
            if replaced == nil {
                replaced = node.arguments
            }
            replaced?[index] = argument
        }
        guard let replaced else { return (node, false) }
        return (ViewNode(api: node.api, arguments: replaced), true)
    }

    private static func withoutLazyRows(_ argument: ViewArgument?, collecting found: inout [Int: [ViewNode]]) -> ViewArgument? {
        switch argument {
        case .view(let child)?:
            let (stripped, changed) = withoutLazyRows(child, collecting: &found)
            return changed ? .view(stripped) : nil
        case .views(let children)?:
            var replaced: [ViewNode]?
            for index in children.indices {
                let (stripped, changed) = withoutLazyRows(children[index], collecting: &found)
                guard changed else { continue }
                if replaced == nil {
                    replaced = children
                }
                replaced?[index] = stripped
            }
            return replaced.map { .views($0) }
        default:
            return nil
        }
    }
}

private struct WeakRowLease {
    weak var lease: RowLease?
}

@MainActor
final class LazyRowStore: ObservableObject {
    private(set) var built: [Int: ViewNode] = [:]
    private(set) var tokens: RenderContext?
    private(set) var tokensVersion = 0
    private var leases: [Int: [WeakRowLease]] = [:]

    private var received: [ViewNode]?

    func update(tokens: RenderContext, rows: [ViewNode]) -> Int {
        if !rendersAlike(self.tokens, tokens) {
            tokensVersion &+= 1
        }
        self.tokens = tokens
        receive(rows, owner: tokens.lazyRows?.owner)
        return tokensVersion
    }

    private(set) var rowsOwner: Int?
    weak var deliveries: LazyRowDeliveries?

    func holds(_ row: ViewNode, for lease: RowLease) -> Bool {
        lease.belongs(to: rowsOwner) && lease.accepts(row)
    }

    @discardableResult
    func receive(_ rows: [ViewNode], owner: Int?, announcing: Bool = true) -> Set<Int> {
        guard rows != received else { return [] }
        received = rows
        rowsOwner = owner
        let next = Dictionary(rows.map { ($0.int(rowIndexArgument) ?? -1, $0) }, uniquingKeysWith: { first, _ in first })
        let changedRows = deliver(next, announcing: announcing)
        built = next
        return changedRows
    }

    var leasedIndices: Set<Int> {
        Set(leases.compactMap { index, holders in holders.contains { $0.lease?.index == index } ? index : nil })
    }

    func register(_ lease: RowLease) {
        let index = lease.index
        var holders = leases[index] ?? []
        guard !holders.contains(where: { $0.lease === lease }) else { return }
        holders.removeAll { $0.lease == nil || $0.lease?.index != index }
        holders.append(WeakRowLease(lease: lease))
        leases[index] = holders
    }

    private func deliver(_ next: [Int: ViewNode], announcing: Bool) -> Set<Int> {
        var changedRows: Set<Int> = []
        for (index, holders) in leases {
            let alive = holders.filter { $0.lease?.index == index }
            guard !alive.isEmpty else {
                leases[index] = nil
                continue
            }
            if alive.count != holders.count {
                leases[index] = alive
            }
            guard let row = next[index] else { continue }
            for holder in alive where holder.lease?.belongs(to: rowsOwner) == true {
                if holder.lease?.offer(row, announcing: announcing) == true {
                    changedRows.insert(index)
                }
            }
        }
        return changedRows
    }

    private func rendersAlike(_ old: RenderContext?, _ new: RenderContext) -> Bool {
        guard let old else { return false }
        return old == new && old.lazyRows?.owner == new.lazyRows?.owner
    }
}

struct LazyRowsView: View {
    let node: ViewNode
    let tokens: RenderContext
    let editing: ListEditActions?
    @StateObject private var sizes = LazyRowSizes()
    @StateObject private var store = LazyRowStore()
    @Environment private var siteRevision: Int

    init(node: ViewNode, tokens: RenderContext, editing: ListEditActions? = nil) {
        self.node = node
        self.tokens = tokens
        self.editing = editing
        _siteRevision = Environment(\EnvironmentValues.[lazyRowSite: node.int(lazySiteArgument) ?? 0])
    }

    var body: some View {
        let _ = siteRevision
        let site = node.int(lazySiteArgument) ?? 0
        #if DEBUG
        let _ = (tokens.owner as? ProgramModel)?.noteLazyRowSiteBody(site)
        #endif
        let tokensVersion = store.update(tokens: tokens, rows: tokens.lazyDeliveries?.attach(store, site: site) ?? node.views(lazyRowsArgument))
        let store = store
        let sizes = sizes
        let captureVersion = node.int(lazyCaptureVersionArgument) ?? 0
        if let editing {
            ForEach(LazyRowReferences(node), id: \.elementID) { reference in
                let _ = withExtendedLifetime(captureVersion) {}
                LazyListRowSlot(site: site, reference: reference, store: store, tokensVersion: tokensVersion, sizes: sizes)
            }
            .onDelete(perform: editing.onDelete)
            .onMove(perform: editing.onMove)
        } else if node.int(lazyListRowArgument) == 1 {
            ForEach(LazyRowReferences(node), id: \.elementID) { reference in
                let _ = withExtendedLifetime(captureVersion) {}
                LazyListRowSlot(site: site, reference: reference, store: store, tokensVersion: tokensVersion, sizes: sizes)
            }
        } else {
            ForEach(LazyRowReferences(node), id: \.elementID) { reference in
                let _ = withExtendedLifetime(captureVersion) {}
                _UnaryViewAdaptor(LazyRowSlot(site: site, reference: reference, store: store, tokensVersion: tokensVersion, sizes: sizes))
            }
        }
    }
}

let unmeasuredLazyListRowHeight: CGFloat = 1

#if os(iOS)
let listRowPlaceholderShortfall: CGFloat = 0.5
#else
let listRowPlaceholderShortfall: CGFloat = 0
#endif

func listRowPlaceholderHeight(after measured: CGFloat?) -> CGFloat {
    guard let measured else { return unmeasuredLazyListRowHeight }
    return max(measured - listRowPlaceholderShortfall, unmeasuredLazyListRowHeight)
}

@MainActor
private func lazyRowLease(site: Int, reference: LazyRowReference, store: LazyRowStore) -> StateObject<RowLease> {
    StateObject(wrappedValue: RowLease(site: site, reference: reference, handlers: store.tokens?.lazyRows))
}

private func lazyRowRevision(site: Int, reference: LazyRowReference) -> Environment<Int> {
    Environment(\EnvironmentValues.[lazyRowSite: site, index: reference.index])
}

@MainActor
private func openLazyRowSlot(site: Int, reference: LazyRowReference, store: LazyRowStore, lease: RowLease, revision: Int) -> RenderContext? {
    let tokens = store.tokens
    _ = revision
    _ = lease.delivery.version
    #if DEBUG
    _ = (tokens?.owner as? ProgramModel)?.noteLazyRowSlotBody()
    #endif
    lease.renewIfNeeded(site: site, reference: reference, handlers: tokens?.lazyRows)
    store.register(lease)
    return tokens
}

struct LazyListRowSlot: View {
    let site: Int
    let reference: LazyRowReference
    let store: LazyRowStore
    let tokensVersion: Int
    let sizes: LazyRowSizes
    @StateObject private var lease: RowLease
    @Environment private var rowRevision: Int

    init(site: Int, reference: LazyRowReference, store: LazyRowStore, tokensVersion: Int, sizes: LazyRowSizes) {
        self.site = site
        self.reference = reference
        self.store = store
        self.tokensVersion = tokensVersion
        self.sizes = sizes
        _lease = lazyRowLease(site: site, reference: reference, store: store)
        _rowRevision = lazyRowRevision(site: site, reference: reference)
    }

    var body: some View {
        let tokens = openLazyRowSlot(site: site, reference: reference, store: store, lease: lease, revision: rowRevision)
        let row = tokens.flatMap { currentLazyRow(reference: reference, store: store, lease: lease, sizes: sizes, tokens: $0) }
        LazyRowSizeRecorder(sizes: sizes, records: row != nil) {
            if let tokens, let row {
                SlotChildren(nodes: row.views(1), tokens: tokens)
            } else {
                let _ = tokens?.lazyRetry?.epoch
                Color.clear.frame(height: listRowPlaceholderHeight(after: sizes.last?.height))
            }
        }
    }
}

@MainActor
private func currentLazyRow(reference: LazyRowReference, store: LazyRowStore, lease: RowLease, sizes: LazyRowSizes, tokens: RenderContext) -> ViewNode? {
    let row = findLazyRow(reference: reference, store: store, lease: lease, sizes: sizes, tokens: tokens)
    lease.shown = row
    return row
}

@MainActor
private func findLazyRow(reference: LazyRowReference, store: LazyRowStore, lease: RowLease, sizes: LazyRowSizes, tokens: RenderContext) -> ViewNode? {
    if let built = store.built[reference.index], store.holds(built, for: lease) {
        return built
    }
    guard let handlers = tokens.lazyRows else { return nil }
    let batches = handlers.completedBatches()
    if let cached = lease.cached, cached.batch == batches {
        return cached.node
    }
    let request = LazyRowRequest(
        site: lease.site, index: reference.index, key: lease.key, generation: lease.generation, sizesItsSite: sizes.last == nil
    )
    switch handlers.build(request) {
    case .built(let node):
        lease.cached = (node, batches)
        return node
    case .deferredToTheNextTurn:
        tokens.lazyRetry?.bumpNextTurn()
        return nil
    case .unavailable:
        tokens.lazyRowUnavailable()
        return nil
    case .waitingForABatch:
        tokens.lazyRowNeedsABatch()
        return nil
    case .deferredUntilTheBatchEnds:
        return nil
    }
}

struct LazyRowSlot: View {
    let site: Int
    let reference: LazyRowReference
    let store: LazyRowStore
    let tokensVersion: Int
    let sizes: LazyRowSizes
    @StateObject private var lease: RowLease
    @Environment private var rowRevision: Int

    init(site: Int, reference: LazyRowReference, store: LazyRowStore, tokensVersion: Int, sizes: LazyRowSizes) {
        self.site = site
        self.reference = reference
        self.store = store
        self.tokensVersion = tokensVersion
        self.sizes = sizes
        _lease = lazyRowLease(site: site, reference: reference, store: store)
        _rowRevision = lazyRowRevision(site: site, reference: reference)
    }

    var body: some View {
        let tokens = openLazyRowSlot(site: site, reference: reference, store: store, lease: lease, revision: rowRevision)
        if let tokens, let row = currentRow(tokens) {
            LazyRowSizeRecorder(sizes: sizes) {
                SlotChildren(nodes: row.views(1), tokens: tokens)
            }
        } else {
            let _ = tokens?.lazyRetry?.epoch
            let size = sizes.last ?? CGSize(width: unmeasuredLazyRowSide, height: unmeasuredLazyRowSide)
            Color.clear.frame(width: size.width, height: size.height)
        }
    }

    @MainActor
    private func currentRow(_ tokens: RenderContext) -> ViewNode? {
        currentLazyRow(reference: reference, store: store, lease: lease, sizes: sizes, tokens: tokens)
    }
}

private struct LazyRowRevisionsKey: EnvironmentKey {
    static let defaultValue = LazyRowRevisions()
}

struct LazyRowRevisions: Equatable {
    private var generation = 0
    private var revisions: [Int: [Int: Int]] = [:]
    private var siteRevisions: [Int: Int] = [:]

    func revision(site: Int, index: Int) -> Int {
        revisions[site]?[index] ?? 0
    }

    func revision(site: Int) -> Int {
        siteRevisions[site] ?? 0
    }

    mutating func keep(sites: Dictionary<Int, LazyRowSiteRows>.Keys) {
        revisions = revisions.filter { sites.contains($0.key) }
        siteRevisions = siteRevisions.filter { sites.contains($0.key) }
    }

    var entryCount: Int {
        revisions.values.reduce(0) { $0 + $1.count }
    }

    mutating func advance(site: Int, rows: Set<Int>, keeping leased: Set<Int>) {
        generation &+= 1
        siteRevisions[site] = generation
        guard !rows.isEmpty else { return }
        var rowRevisions = revisions.removeValue(forKey: site) ?? [:]
        rowRevisions = rowRevisions.filter { leased.contains($0.key) }
        for index in rows {
            rowRevisions[index] = generation
        }
        revisions[site] = rowRevisions
    }

    static func == (lhs: LazyRowRevisions, rhs: LazyRowRevisions) -> Bool {
        lhs.generation == rhs.generation
    }
}

extension EnvironmentValues {
    var lazyRowRevisions: LazyRowRevisions {
        get { self[LazyRowRevisionsKey.self] }
        set { self[LazyRowRevisionsKey.self] = newValue }
    }

    subscript(lazyRowSite site: Int, index index: Int) -> Int {
        lazyRowRevisions.revision(site: site, index: index)
    }

    subscript(lazyRowSite site: Int) -> Int {
        lazyRowRevisions.revision(site: site)
    }
}
