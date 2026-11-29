import EngineBytecode
import EngineVM
import Foundation
import Synchronization

public let lazyRowBuildTimePerTurn = Duration.milliseconds(4)

public enum LazyRowMode: Sendable, Equatable {
    case eager
    case onDemand
}

public struct LazyRowTurnLimits: Sendable, Equatable {
    public let steps: Int
    public let rowSteps: Int
    public let buildTime: Duration

    public init(steps: Int, rowSteps: Int = maximumLazyRowSteps, buildTime: Duration) {
        self.steps = steps
        self.rowSteps = rowSteps
        self.buildTime = buildTime
    }

    public static let standard = LazyRowTurnLimits(steps: maximumLazyRowStepsPerTurn, buildTime: lazyRowBuildTimePerTurn)
    public static let stepsOnly = LazyRowTurnLimits(steps: maximumLazyRowStepsPerTurn, buildTime: .seconds(3600))
    public static let unlimited = LazyRowTurnLimits(steps: .max, rowSteps: defaultEventSteps, buildTime: .seconds(3600))
}

private let lazyRowOwners = Atomic<Int>(0)

final class LazyRowLedger: @unchecked Sendable {
    let owner = lazyRowOwners.add(1, ordering: .relaxed).newValue
    var limits = LazyRowTurnLimits.standard
    var completedBatches = 0
    var deferredDuringABatch = false
    var turnSteps = 0
    var turnRows = 0
    var builds = 0
    var requests = 0
    var deferrals = 0
    var turnBuildTime = Duration.zero
    var longestTurnBuildTime = Duration.zero
    var longestRowSteps = 0
    var isPathSweepScheduled = false
    private var isTurnOpen = false
    private var taken = (requests: 0, builds: 0, deferrals: 0)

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
        turnRows = 0
        longestTurnBuildTime = max(longestTurnBuildTime, turnBuildTime)
        turnBuildTime = .zero
    }

    var isTurnSpent: Bool {
        turnRows > 0 && (turnSteps >= limits.steps || turnBuildTime >= limits.buildTime)
    }

    var allowance: Int {
        guard turnRows > 0 else { return limits.rowSteps }
        return min(limits.rowSteps, limits.steps - turnSteps)
    }

    func takeStatistics() -> LazyRowStatistics {
        let statistics = LazyRowStatistics(
            requests: requests - taken.requests, builds: builds - taken.builds, deferrals: deferrals - taken.deferrals,
            longestTurnBuildTime: max(longestTurnBuildTime, turnBuildTime), longestRowSteps: longestRowSteps
        )
        taken = (requests, builds, deferrals)
        longestTurnBuildTime = .zero
        longestRowSteps = 0
        return statistics
    }
}

public struct LazyRowStatistics: Sendable, Equatable {
    public let requests: Int
    public let builds: Int
    public let deferrals: Int
    public let longestTurnBuildTime: Duration
    public let longestRowSteps: Int
}

extension ProgramSession {
    @MainActor public var lazyRowHandlers: LazyRowHandlers {
        LazyRowHandlers(
            owner: lazyRowLedger.owner,
            lease: { [weak self] site, key, index, holder in self?.leaseLazyRow(site: site, key: key, index: index, holder: holder) ?? 0 },
            release: { [weak self] site, key, generation, holder in self?.releaseLazyRow(site: site, key: key, generation: generation, holder: holder) },
            build: { [weak self] request in self?.buildLazyRow(request) ?? .unavailable },
            completedBatches: { [weak self] in self?.lazyRowLedger.completedBatches ?? 0 },
            takeDeferredDuringABatch: { [weak self] in self?.takeLazyRowsDeferredDuringABatch() ?? false },
            splice: { [weak self] tree in self?.splicingLazyRows(into: tree) ?? tree }
        )
    }

    public var leasedLazyRowCount: Int {
        machine.leasedLazyRowCount
    }

    public var lazyRowBuilds: Int {
        lazyRowLedger.builds
    }

    public var lazyRowTurnLimits: LazyRowTurnLimits {
        get { lazyRowLedger.limits }
        set { lazyRowLedger.limits = newValue }
    }

    public func takeLazyRowStatistics() -> LazyRowStatistics {
        lazyRowLedger.takeStatistics()
    }

    @MainActor
    public func finishLazyRowTurn() {
        lazyRowLedger.closeTurn()
        sweepReleasedLazyRows()
    }

    @MainActor
    public func splicingLazyRows(into tree: ViewNode) -> ViewNode {
        guard !isClosed else { return tree }
        return machine.splicingLazyRows(into: tree)
    }

    @MainActor
    public func leaseLazyRow(site: Int, key: LazyRowKey, index: Int, holder: LazyRowHolder = LazyRowHolder()) -> Int {
        guard !isClosed else { return 0 }
        return machine.leaseLazyRow(site: site, key: key, index: index, holder: holder, freeing: !isHandling)
    }

    @MainActor
    public func releaseLazyRow(site: Int, key: LazyRowKey, generation: Int, holder: LazyRowHolder) {
        guard !isClosed else { return }
        machine.releaseLazyRow(site: site, key: key, generation: generation, holder: holder, freeing: !isHandling)
        scheduleLazyRowSweep()
    }

    @MainActor private func scheduleLazyRowSweep() {
        guard machine.hasReleasedLazyRowPaths, !lazyRowLedger.isPathSweepScheduled else { return }
        lazyRowLedger.isPathSweepScheduled = true
        DispatchQueue.main.async { [weak self] in
            self?.sweepReleasedLazyRows()
        }
    }

    @MainActor private func sweepReleasedLazyRows() {
        lazyRowLedger.isPathSweepScheduled = false
        guard !isClosed, !isHandling else { return }
        machine.sweepReleasedLazyRowPaths()
    }

    @MainActor private func takeLazyRowsDeferredDuringABatch() -> Bool {
        defer { lazyRowLedger.deferredDuringABatch = false }
        return lazyRowLedger.deferredDuringABatch
    }

    @MainActor
    public func buildLazyRow(_ request: LazyRowRequest) -> LazyRowOutcome {
        guard !isClosed, case .rendered = outcome else { return .unavailable }
        let ledger = lazyRowLedger
        ledger.requests += 1
        guard !isHandling else {
            ledger.deferredDuringABatch = true
            ledger.deferrals += 1
            return .deferredUntilTheBatchEnds
        }
        guard !machine.lazyRowNeedsABatch(request) else { return .waitingForABatch }
        ledger.openTurnIfNeeded()
        guard !ledger.isTurnSpent else {
            ledger.deferrals += 1
            return .deferredToTheNextTurn
        }
        let allowance = ledger.allowance
        let started = ContinuousClock.now
        let build = machine.buildLazyRow(request, allowingSteps: allowance)
        ledger.turnBuildTime += started.duration(to: .now)
        ledger.turnRows += 1
        switch build {
        case .built(let node, let steps):
            ledger.turnSteps += steps
            ledger.builds += 1
            ledger.longestRowSteps = max(ledger.longestRowSteps, steps)
            return .built(node)
        case .refused:
            return .unavailable
        case .failed(let trap, _) where trap.reason == .stepLimitExceeded && allowance < ledger.limits.rowSteps:
            ledger.turnSteps = max(ledger.turnSteps, ledger.limits.steps)
            ledger.deferrals += 1
            return .deferredToTheNextTurn
        case .failed(let trap, _) where trap.reason == .stepLimitExceeded:
            ledger.turnSteps = max(ledger.turnSteps, ledger.limits.steps)
            ledger.deferrals += 1
            machine.markLazyRowNeedingABatch(request)
            return .waitingForABatch
        case .failed(let trap, _):
            stopForShapeFailure(runtimeShapeTrap(trap))
            return .unavailable
        }
    }
}
