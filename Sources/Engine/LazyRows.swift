import EngineBytecode
import EngineVM
import Foundation

final class LazyRowLedger: @unchecked Sendable {
    var completedBatches = 0
    var deferredDuringABatch = false
    var turnSteps = 0
    var builds = 0
    private var isTurnOpen = false

    func openTurnIfNeeded() {
        guard !isTurnOpen, Thread.isMainThread else { return }
        isTurnOpen = true
        DispatchQueue.main.async { [weak self] in
            self?.closeTurn()
        }
    }

    func closeTurn() {
        isTurnOpen = false
        turnSteps = 0
    }
}

extension ProgramSession {
    @MainActor public var lazyRowHandlers: LazyRowHandlers {
        LazyRowHandlers(
            lease: { [weak self] site, key, index in self?.leaseLazyRow(site: site, key: key, index: index) ?? 0 },
            release: { [weak self] site, key, generation in self?.releaseLazyRow(site: site, key: key, generation: generation) },
            build: { [weak self] request in self?.buildLazyRow(request) ?? .unavailable },
            completedBatches: { [weak self] in self?.lazyRowLedger.completedBatches ?? 0 },
            takeDeferredDuringABatch: { [weak self] in self?.takeLazyRowsDeferredDuringABatch() ?? false }
        )
    }

    public var leasedLazyRowCount: Int {
        machine.leasedLazyRowCount
    }

    public var lazyRowBuilds: Int {
        lazyRowLedger.builds
    }

    public func finishLazyRowTurn() {
        lazyRowLedger.closeTurn()
    }

    @MainActor
    public func leaseLazyRow(site: Int, key: LazyRowKey, index: Int) -> Int {
        guard !isClosed else { return 0 }
        return machine.leaseLazyRow(site: site, key: key, index: index)
    }

    @MainActor
    public func releaseLazyRow(site: Int, key: LazyRowKey, generation: Int) {
        guard !isClosed else { return }
        machine.releaseLazyRow(site: site, key: key, generation: generation)
    }

    @MainActor private func takeLazyRowsDeferredDuringABatch() -> Bool {
        defer { lazyRowLedger.deferredDuringABatch = false }
        return lazyRowLedger.deferredDuringABatch
    }

    @MainActor
    public func buildLazyRow(_ request: LazyRowRequest) -> LazyRowOutcome {
        guard !isClosed, case .rendered = outcome else { return .unavailable }
        guard !isHandling else {
            lazyRowLedger.deferredDuringABatch = true
            return .deferredUntilTheBatchEnds
        }
        lazyRowLedger.openTurnIfNeeded()
        guard lazyRowLedger.turnSteps < maximumLazyRowStepsPerTurn else { return .deferredToTheNextTurn }
        switch machine.buildLazyRow(request, allowingSteps: maximumLazyRowSteps) {
        case .built(let node, let steps):
            lazyRowLedger.turnSteps += steps
            lazyRowLedger.builds += 1
            return .built(node)
        case .refused:
            return .unavailable
        case .failed(let trap, _):
            let reason = trap.reason == .stepLimitExceeded ? MachineTrap(reason: .lazyRowTooSlow, position: trap.position) : trap
            stopForShapeFailure(runtimeShapeTrap(reason))
            return .unavailable
        }
    }
}
