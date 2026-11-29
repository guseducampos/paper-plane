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

final class LazyRowSizes: ObservableObject {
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

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard let row = subviews.first else { return .zero }
        let size = row.sizeThatFits(proposal)
        sizes.recordMeasured(size)
        return size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        sizes.recordPlaced(bounds.size)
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

final class RowLease: ObservableObject, @unchecked Sendable {
    private(set) var site: Int
    private(set) var key: LazyRowKey
    private(set) var generation = 0
    private var owner: Int?
    private var holder = LazyRowHolder()
    private var release: (@MainActor (Int, LazyRowKey, Int, LazyRowHolder) -> Void)?
    var cached: (node: ViewNode, batch: Int)?

    @MainActor
    init(site: Int, reference: LazyRowReference, tokens: RenderContext) {
        self.site = site
        key = reference.key
        take(site: site, reference: reference, tokens: tokens)
    }

    @MainActor
    func renewIfNeeded(site: Int, reference: LazyRowReference, tokens: RenderContext) {
        guard tokens.lazyRows?.owner != owner || site != self.site || reference.key != key else { return }
        holder.markGone()
        release?(self.site, key, generation, holder)
        take(site: site, reference: reference, tokens: tokens)
    }

    @MainActor
    private func take(site: Int, reference: LazyRowReference, tokens: RenderContext) {
        self.site = site
        key = reference.key
        owner = tokens.lazyRows?.owner
        holder = LazyRowHolder()
        generation = tokens.lazyRows?.lease(site, reference.key, reference.index, holder) ?? 0
        release = tokens.lazyRows?.release
        cached = nil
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

struct LazyRowsView: View {
    let node: ViewNode
    let tokens: RenderContext
    @StateObject private var sizes = LazyRowSizes()

    var body: some View {
        let site = node.int(lazySiteArgument) ?? 0
        let built = Dictionary(node.views(lazyRowsArgument).map { ($0.int(rowIndexArgument) ?? -1, $0) }, uniquingKeysWith: { first, _ in first })
        ForEach(LazyRowReferences(node), id: \.elementID) { reference in
            _UnaryViewAdaptor(LazyRowSlot(site: site, reference: reference, built: built[reference.index], tokens: tokens, sizes: sizes))
        }
    }
}

struct LazyRowSlot: View {
    let site: Int
    let reference: LazyRowReference
    let built: ViewNode?
    let tokens: RenderContext
    let sizes: LazyRowSizes
    @StateObject private var lease: RowLease

    init(site: Int, reference: LazyRowReference, built: ViewNode?, tokens: RenderContext, sizes: LazyRowSizes) {
        self.site = site
        self.reference = reference
        self.built = built
        self.tokens = tokens
        self.sizes = sizes
        _lease = StateObject(wrappedValue: RowLease(site: site, reference: reference, tokens: tokens))
    }

    var body: some View {
        let _ = lease.renewIfNeeded(site: site, reference: reference, tokens: tokens)
        if let row = currentRow() {
            LazyRowSizeRecorder(sizes: sizes) {
                SlotChildren(nodes: row.views(1), tokens: tokens)
            }
        } else {
            let _ = tokens.lazyRetry?.epoch
            let size = sizes.last ?? CGSize(width: unmeasuredLazyRowSide, height: unmeasuredLazyRowSide)
            Color.clear.frame(width: size.width, height: size.height)
        }
    }

    @MainActor
    private func currentRow() -> ViewNode? {
        if let built, let generation = built.int(rowGenerationArgument), generation == 0 || generation == lease.generation {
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
}

