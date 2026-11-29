import EngineBytecode
import EngineVM
import Foundation
import Synchronization

public let lazyRowBuildTimePerTurn = Duration.milliseconds(4)
public let lazyRowSizingTimePerTurn = Duration.milliseconds(12)

public enum LazyRowMode: Sendable, Equatable {
    case eager
    case onDemand
}

public struct LazyRowTurnLimits: Sendable, Equatable {
    public let steps: Int
    public let rowSteps: Int
    public let buildTime: Duration
    public let sizingSteps: Int
    public let sizingTime: Duration

    public init(
        steps: Int, rowSteps: Int = maximumLazyRowSteps, buildTime: Duration,
        sizingSteps: Int = maximumLazyRowSizingSteps, sizingTime: Duration = lazyRowSizingTimePerTurn
    ) {
        self.steps = steps
        self.rowSteps = rowSteps
        self.buildTime = buildTime
        self.sizingSteps = sizingSteps
        self.sizingTime = sizingTime
    }

    public static let standard = LazyRowTurnLimits(steps: maximumLazyRowStepsPerTurn, buildTime: lazyRowBuildTimePerTurn)
    public static let stepsOnly = LazyRowTurnLimits(steps: maximumLazyRowStepsPerTurn, buildTime: .seconds(3600), sizingTime: .seconds(3600))
    public static let unlimited = LazyRowTurnLimits(
        steps: .max, rowSteps: defaultEventSteps, buildTime: .seconds(3600), sizingSteps: defaultEventSteps, sizingTime: .seconds(3600)
    )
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
    var hasSizedASiteThisTurn = false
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
        hasSizedASiteThisTurn = false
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

    public func holdsLazyRowLease(for key: LazyRowKey) -> Bool {
        machine.holdsLazyRowLease(for: key)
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

    @MainActor func scheduleLazyRowSweep() {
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
            machine.markLazyRowDeferred(request)
            return .deferredUntilTheBatchEnds
        }
        guard !machine.lazyRowNeedsABatch(request) else { return .waitingForABatch }
        if let built = machine.lazyRowBuiltSinceTheRender(request) {
            return .built(built)
        }
        ledger.openTurnIfNeeded()
        let sizesItsSite = request.sizesItsSite && !ledger.hasSizedASiteThisTurn && ledger.turnBuildTime < ledger.limits.sizingTime
        guard sizesItsSite || !ledger.isTurnSpent else {
            ledger.deferrals += 1
            machine.markLazyRowDeferred(request)
            return .deferredToTheNextTurn
        }
        let rowAllowance = ledger.allowance
        let allowance = sizesItsSite ? max(ledger.limits.sizingSteps, rowAllowance) : rowAllowance
        let isFirstRowOfTheTurn = ledger.turnRows == 0
        let started = ContinuousClock.now
        ledger.hasSizedASiteThisTurn = ledger.hasSizedASiteThisTurn || sizesItsSite
        let timeLeft = (sizesItsSite ? ledger.limits.sizingTime : ledger.limits.buildTime) - ledger.turnBuildTime
        let untimedSteps = sizesItsSite ? rowAllowance : lazyRowTimeCheckSteps
        let build = machine.buildLazyRow(request, allowingSteps: allowance, timedAfter: untimedSteps, until: started + timeLeft)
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
        case .failed(let trap, _) where trap.reason == .stepLimitExceeded && !isFirstRowOfTheTurn && !sizesItsSite:
            ledger.turnSteps = max(ledger.turnSteps, ledger.limits.steps)
            ledger.deferrals += 1
            machine.markLazyRowDeferred(request)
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
