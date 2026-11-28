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
    @ObservationIgnored private var isScheduled = false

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

final class RowLease: ObservableObject, @unchecked Sendable {
    let site: Int
    let key: LazyRowKey
    let generation: Int
    private let release: (@MainActor (Int, LazyRowKey, Int) -> Void)?
    private let noteRelease: (@MainActor () -> Void)?
    var cached: (node: ViewNode, batch: Int)?

    @MainActor
    init(site: Int, reference: LazyRowReference, tokens: RenderContext) {
        self.site = site
        key = reference.key
        generation = tokens.lazyRows?.lease(site, reference.key, reference.index) ?? 0
        release = tokens.lazyRows?.release
        noteRelease = tokens.lazyRowReleased
    }

    deinit {
        guard let release else { return }
        let site = site
        let key = key
        let generation = generation
        let noteRelease = noteRelease
        Task { @MainActor in
            release(site, key, generation)
            noteRelease?()
        }
    }
}

struct LazyRowsView: View {
    let node: ViewNode
    let tokens: RenderContext

    var body: some View {
        let site = node.int(lazySiteArgument) ?? 0
        let built = Dictionary(node.views(lazyRowsArgument).map { ($0.int(rowIndexArgument) ?? -1, $0) }, uniquingKeysWith: { first, _ in first })
        ForEach(LazyRowReferences(node), id: \.elementID) { reference in
            _UnaryViewAdaptor(LazyRowSlot(site: site, reference: reference, built: built[reference.index], tokens: tokens))
        }
    }
}

struct LazyRowSlot: View {
    let site: Int
    let reference: LazyRowReference
    let built: ViewNode?
    let tokens: RenderContext
    @StateObject private var lease: RowLease

    init(site: Int, reference: LazyRowReference, built: ViewNode?, tokens: RenderContext) {
        self.site = site
        self.reference = reference
        self.built = built
        self.tokens = tokens
        _lease = StateObject(wrappedValue: RowLease(site: site, reference: reference, tokens: tokens))
    }

    var body: some View {
        if let row = currentRow() {
            SlotChildren(nodes: row.views(1), tokens: tokens)
        } else {
            let _ = tokens.lazyRetry?.epoch
            Color.clear.frame(width: 1, height: 1)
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
        let request = LazyRowRequest(site: site, index: reference.index, key: reference.key, generation: lease.generation)
        switch handlers.build(request) {
        case .built(let node):
            lease.cached = (node, batches)
            tokens.lazyRowAnswered()
            return node
        case .deferredToTheNextTurn:
            tokens.lazyRetry?.bumpNextTurn()
            return nil
        case .unavailable:
            tokens.lazyRowAnswered()
            return nil
        case .deferredUntilTheBatchEnds:
            return nil
        }
    }
}
