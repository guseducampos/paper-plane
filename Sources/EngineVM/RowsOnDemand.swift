import EngineBytecode
import Synchronization

public enum LazyRowKey: Hashable, Sendable {
    case number(Int)
    case text(String)
}

public struct LazyRowRequest: Hashable, Sendable {
    public let site: Int
    public let index: Int
    public let key: LazyRowKey
    public let generation: Int
    public let sizesItsSite: Bool

    public init(site: Int, index: Int, key: LazyRowKey, generation: Int, sizesItsSite: Bool = false) {
        self.site = site
        self.index = index
        self.key = key
        self.generation = generation
        self.sizesItsSite = sizesItsSite
    }
}

public struct LazyRowBuildFrame {
    let request: LazyRowRequest
    let site: LazySite
    let outerSteps: Int
    let outerTracking: WriteTracking
    let outerNotesAreArmed: Bool
    let outerSuspension: Suspension
    let outerEnvironment: [EnvironmentEntry]
    let outerDepth: Int
    let firstStep: Int
    let outerGlobalRaw: [Int]
    let outerGlobalRefs: [Ref]
}

public enum LazyRowBuild: Sendable {
    case built(ViewNode, steps: Int)
    case refused
    case failed(MachineTrap, steps: Int)
}

struct LazyRowKeys {
    var numbers: [Int] = []
    var texts: [String] = []
    let isText: Bool

    var count: Int { isText ? texts.count : numbers.count }

    func key(at index: Int) -> LazyRowKey {
        isText ? .text(texts[index]) : .number(numbers[index])
    }
}

struct LazySite {
    let lower: Int
    let count: Int
    let keys: LazyRowKeys?
    let place: UInt64
    let depth: Int
    let nesting: ControlNesting
    let costlyNesting: Int
    let unavailableNesting: Int
    let builder: Ref
    let environment: Ref
    var captureSnapshot = CaptureSnapshot.empty
    var captureVersion = 0
}

public final class LazyRowHolder: Sendable {
    private let gone: Atomic<Bool>

    public init() {
        gone = Atomic(false)
    }

    public var isGone: Bool {
        gone.load(ordering: .acquiring)
    }

    public func markGone() {
        gone.store(true, ordering: .releasing)
    }
}

struct OnDemandRow {
    let node: ViewNode
    let index: Int
    let generation: Int
    let nodes: Int
    let actions: [RecordedAction]
    let bindings: [(key: BindingKey, id: Int, root: ObjectPointer?)]
    let identities: [(key: Int, identity: Int)]
    let paths: Set<Int>
}

struct LazyLease {
    let generation: Int
    var index: Int
    var holders: [LazyRowHolder]
    var needsABatch = false
    var isDeferred = false

    var hasALiveHolder: Bool {
        holders.contains { !$0.isGone }
    }
}

struct LazyRowState {
    var sites: [Int: LazySite] = [:]
    var leases: [Int: [LazyRowKey: LazyLease]] = [:]
    var duplicateChecks: [Int: (keys: LazyRowKeys, hasDuplicates: Bool)] = [:]
    var nextGeneration = 1
    var nodesSinceRender = 0
    var onDemandNodes = 0
    var onDemandRows: [Int: [LazyRowKey: OnDemandRow]] = [:]
    var releasedDuringABatch: [OnDemandRow] = []
    var releasedPaths: Set<Int> = []
    var partialPaths: [Int: [LazyRowKey: Set<Int>]] = [:]
    var siteDepths: [Int: Int] = [:]
    var depth = 0
    var buildsOnDemand = false
}

public let maximumLazyRowNesting = 3
public let lazyRowTimeCheckSteps = 1_000
let enterLazyRowsMarker = -3
let leaveLazyRowsMarker = -2

private let lazyEnvironmentFunction: Int32 = -7
private let lazyRowsArgument = 7
private let lazySiteArgument = 3
private let lazyRowsNodeArgument = 5
private let rowIndexArgument = 3
private let rowGenerationArgument = 4

extension Machine {
    func performLazyRowOperation(_ operation: LibraryOperation, _ registers: LibraryRegisters) -> TrapReason? {
        switch operation {
        case .lazyRowSite:
            lazyRows.siteDepths[currentViewPath] = lazyRows.depth
            registers.resultRaw[0] = currentViewPath
            heap.release(registers.resultRefs[0])
            registers.resultRefs[0] = environmentSnapshot()
        case .lazyRowGeneration:
            if registers.raw[0] == enterLazyRowsMarker {
                lazyRows.depth += 1
            } else if registers.raw[0] == leaveLazyRowsMarker {
                lazyRows.depth = max(lazyRows.depth - 1, 0)
            } else if registers.raw[0] < 0 {
                registers.resultRaw[0] = pendingRowGeneration
            } else {
                pendingRowGeneration = registers.raw[0]
            }
        case .lazyRowLeases:
            return leasedRows(registers)
        default:
            return nil
        }
        return nil
    }

    private func environmentSnapshot() -> Ref {
        let entries = objects.environment
        guard !entries.isEmpty else { return nil }
        let snapshot = heap.makeStorage(function: lazyEnvironmentFunction, rawCount: entries.count, refCount: entries.count)
        let storage = storagePointer(snapshot)
        let storageRaw = storage.rawSlots
        let storageRefs = storage.refSlots
        for (index, entry) in entries.enumerated() {
            storageRaw[index] = entry.key
            retain(entry.object)
            storageRefs[index] = entry.object
        }
        return snapshot
    }

    private func leasedRows(_ registers: LibraryRegisters) -> TrapReason? {
        let site = registers.raw[0]
        let lower = registers.raw[1]
        let count = registers.raw[2]
        let isText = registers.raw[3] != 0
        guard count <= lazyRowCap(isListRow: registers.raw[4] == 1) else { return .tooManyLazyRows }
        let keys = lazyRowKeys(registers.refs[0], count: count, isText: isText)
        var pairs: [Int] = []
        if !lazyRows.buildsOnDemand || lazyRows.depth >= maximumLazyRowNesting || keys.map({ hasDuplicateKeys($0, site: site) }) == true {
            pairs.reserveCapacity(count * 2)
            for index in 0..<count {
                pairs.append(index)
                pairs.append(0)
            }
        } else {
            pairs = leasedPairs(site: site, lower: lower, count: count, keys: keys)
        }
        heap.release(registers.resultRefs[0])
        let array = heap.makeArray(rawStride: 1, refStride: 0, capacity: pairs.count)
        registers.resultRefs[0] = array
        let stored = arrayPointer(array)
        if let raw = stored.pointee.raw {
            for (index, value) in pairs.enumerated() {
                raw[index] = value
            }
            stored.pointee.count = pairs.count
        }
        return nil
    }

    private func leasedPairs(site: Int, lower: Int, count: Int, keys: LazyRowKeys?) -> [Int] {
        guard var leases = lazyRows.leases[site], !leases.isEmpty else { return [] }
        var positions: [LazyRowKey: Int]?
        var found: [(index: Int, generation: Int)] = []
        for (key, lease) in leases {
            let index: Int?
            if let keys {
                if lease.index >= 0, lease.index < keys.count, keys.key(at: lease.index) == key {
                    index = lease.index
                } else {
                    if positions == nil {
                        var table: [LazyRowKey: Int] = [:]
                        for position in (0..<keys.count).reversed() { table[keys.key(at: position)] = position }
                        positions = table
                    }
                    index = positions?[key]
                }
            } else if case .number(let number) = key, number >= lower, number - lower < count {
                index = number - lower
            } else {
                index = nil
            }
            guard let index else { continue }
            leases[key]?.index = index
            leases[key]?.needsABatch = false
            leases[key]?.isDeferred = false
            found.append((index, lease.generation))
        }
        lazyRows.leases[site] = leases
        return found.sorted { $0.index < $1.index }.flatMap { [$0.index, $0.generation] }
    }

    private func hasDuplicateKeys(_ keys: LazyRowKeys, site: Int) -> Bool {
        if let cached = lazyRows.duplicateChecks[site], cached.keys.isText == keys.isText,
           cached.keys.numbers == keys.numbers, cached.keys.texts == keys.texts {
            return cached.hasDuplicates
        }
        let hasDuplicates = keys.isText ? Set(keys.texts).count != keys.count : Set(keys.numbers).count != keys.count
        lazyRows.duplicateChecks[site] = (keys, hasDuplicates)
        return hasDuplicates
    }

    func lazyRowKeys(_ reference: Ref, count: Int) -> LazyRowKeys? {
        guard let reference, reference.pointee.kind == .array else { return nil }
        let array = arrayPointer(reference)
        return lazyRowKeys(reference, count: count, isText: array.pointee.refStride == 1)
    }

    private func lazyRowKeys(_ reference: Ref, count: Int, isText: Bool) -> LazyRowKeys? {
        guard let reference, reference.pointee.kind == .array else { return nil }
        let array = arrayPointer(reference)
        let total = min(array.pointee.count, count)
        var keys = LazyRowKeys(isText: isText)
        if isText {
            guard let refs = array.pointee.refs, array.pointee.refStride == 1 else { return keys }
            keys.texts = (0..<total).map { stringValue(refs[$0]) }
        } else {
            guard let raw = array.pointee.raw, array.pointee.rawStride == 1 else { return keys }
            keys.numbers = Array(UnsafeBufferPointer(start: raw, count: total))
        }
        return keys
    }

    func recordLazySite(_ site: Int, _ record: LazySite) {
        retain(record.builder)
        retain(record.environment)
        if let replaced = lazyRows.sites.updateValue(record, forKey: site) {
            releaseLazySite(replaced)
        }
    }

    private func releaseLazySite(_ site: LazySite) {
        heap.release(site.builder)
        heap.release(site.environment)
        releaseCaptureSnapshot(site.captureSnapshot)
    }

    func sweepLazySites(keeping visited: Set<Int>) {
        forgetOnDemandRows()
        guard !lazyRows.sites.isEmpty || !lazyRows.duplicateChecks.isEmpty else { return }
        for (path, site) in lazyRows.sites where !visited.contains(path) {
            releaseLazySite(site)
        }
        lazyRows.sites = lazyRows.sites.filter { visited.contains($0.key) }
        lazyRows.duplicateChecks = lazyRows.duplicateChecks.filter { visited.contains($0.key) }
    }

    func releaseLazySites() {
        for site in lazyRows.sites.values {
            releaseLazySite(site)
        }
        lazyRows.sites = [:]
        lazyRows.duplicateChecks = [:]
    }

    public func leaseLazyRow(site: Int, key: LazyRowKey, index: Int, holder: LazyRowHolder, freeing: Bool) -> Int {
        if var lease = lazyRows.leases[site]?[key], lease.hasALiveHolder {
            lease.holders.append(holder)
            lease.index = index
            lazyRows.leases[site]?[key] = lease
            return lease.generation
        }
        if lazyRows.leases[site]?[key] != nil {
            dropOnDemandRecords(site: site, key: key, freeing: freeing)
        }
        let generation = lazyRows.nextGeneration
        lazyRows.nextGeneration += 1
        lazyRows.leases[site, default: [:]][key] = LazyLease(generation: generation, index: index, holders: [holder])
        return generation
    }

    public func releaseLazyRow(site: Int, key: LazyRowKey, generation: Int, holder: LazyRowHolder, freeing: Bool) {
        guard var lease = lazyRows.leases[site]?[key], lease.generation == generation else { return }
        lease.holders.removeAll { $0 === holder || $0.isGone }
        guard lease.holders.isEmpty else {
            lazyRows.leases[site]?[key] = lease
            return
        }
        dropOnDemandRecords(site: site, key: key, freeing: freeing)
        lazyRows.leases[site]?[key] = nil
        if lazyRows.leases[site]?.isEmpty == true {
            lazyRows.leases[site] = nil
        }
    }

    private func dropOnDemandRecords(site: Int, key: LazyRowKey, freeing: Bool) {
        if let built = lazyRows.onDemandRows[site]?.removeValue(forKey: key) {
            lazyRows.onDemandNodes -= built.nodes
            if freeing {
                freeTables(of: built, sweepingPaths: true)
            } else {
                lazyRows.releasedDuringABatch.append(built)
            }
        }
        if let partial = lazyRows.partialPaths[site]?.removeValue(forKey: key) {
            lazyRows.releasedPaths.formUnion(partial)
        }
    }

    public func freeLazyRowsReleasedDuringABatch() {
        let released = lazyRows.releasedDuringABatch
        guard !released.isEmpty else { return }
        lazyRows.releasedDuringABatch = []
        for row in released {
            freeTables(of: row, sweepingPaths: true)
        }
    }

    public func lazyRowStillWaits(_ request: LazyRowRequest) -> Bool {
        guard let lease = lazyRows.leases[request.site]?[request.key] else { return false }
        return lease.generation == request.generation && lease.hasALiveHolder && lazyRows.onDemandRows[request.site]?[request.key] == nil
    }

    public var buildsLazyRowsOnDemand: Bool {
        get { lazyRows.buildsOnDemand }
        set { lazyRows.buildsOnDemand = newValue }
    }

    public func lazyRowNeedsABatch(_ request: LazyRowRequest) -> Bool {
        lazyRows.leases[request.site]?[request.key]?.needsABatch == true
    }

    public func markLazyRowNeedingABatch(_ request: LazyRowRequest) {
        guard lazyRows.leases[request.site]?[request.key]?.generation == request.generation else { return }
        lazyRows.leases[request.site]?[request.key]?.needsABatch = true
    }

    public func markLazyRowDeferred(_ request: LazyRowRequest) {
        guard lazyRows.leases[request.site]?[request.key]?.generation == request.generation else { return }
        lazyRows.leases[request.site]?[request.key]?.isDeferred = true
    }

    public var hasReleasedLazyRowPaths: Bool {
        !lazyRows.releasedPaths.isEmpty
    }

    public func sweepReleasedLazyRowPaths() {
        let released = lazyRows.releasedPaths
        guard !released.isEmpty else { return }
        lazyRows.releasedPaths = []
        dropViewState(onPaths: released)
        for (path, site) in lazyRows.sites where released.contains(path) {
            releaseLazySite(site)
        }
        lazyRows.sites = lazyRows.sites.filter { !released.contains($0.key) }
        lazyRows.duplicateChecks = lazyRows.duplicateChecks.filter { !released.contains($0.key) }
    }

    public func splicingLazyRows(into tree: ViewNode) -> ViewNode {
        guard lazyRows.onDemandRows.values.contains(where: { !$0.isEmpty }) else { return tree }
        return splicedNode(tree) ?? tree
    }

    private func splicedNode(_ node: ViewNode) -> ViewNode? {
        var changed: [ViewArgument?]?
        for (position, argument) in node.arguments.enumerated() {
            switch argument {
            case .view(let child)?:
                guard let spliced = splicedNode(child) else { continue }
                changed = changed ?? node.arguments
                changed?[position] = .view(spliced)
            case .views(let children)?:
                guard let spliced = splicedNodes(children) else { continue }
                changed = changed ?? node.arguments
                changed?[position] = .views(spliced)
            default:
                continue
            }
        }
        let arguments = changed ?? node.arguments
        guard node.api == lazyRowsViewAPI, let site = node.int(lazySiteArgument), let built = lazyRows.onDemandRows[site],
              case .views(let rows)? = arguments[lazyRowsNodeArgument] else {
            return changed.map { ViewNode(api: node.api, arguments: $0) }
        }
        let present = Dictionary(
            rows.compactMap { row in row.int(rowIndexArgument).map { ($0, row.int(rowGenerationArgument) ?? 0) } }, uniquingKeysWith: { first, _ in first }
        )
        let added = built.values.filter { present[$0.index] != $0.generation }
        guard !added.isEmpty else { return changed.map { ViewNode(api: node.api, arguments: $0) } }
        let replaced = Set(added.map(\.index))
        let kept = rows.filter { !replaced.contains($0.int(rowIndexArgument) ?? -1) }
        var withRows = arguments
        withRows[lazyRowsNodeArgument] = .views((kept + added.map(\.node)).sorted { ($0.int(rowIndexArgument) ?? 0) < ($1.int(rowIndexArgument) ?? 0) })
        return ViewNode(api: node.api, arguments: withRows)
    }

    private func splicedNodes(_ children: [ViewNode]) -> [ViewNode]? {
        var changed: [ViewNode]?
        for (position, child) in children.enumerated() {
            guard let spliced = splicedNode(child) else { continue }
            changed = changed ?? children
            changed?[position] = spliced
        }
        return changed
    }

    func forgetOnDemandRows() {
        lazyRows.onDemandNodes = 0
        lazyRows.releasedPaths = []
        lazyRows.onDemandRows = [:]
        lazyRows.releasedDuringABatch = []
        lazyRows.partialPaths = [:]
        lazyRows.depth = 0
    }

    private func freeOnDemandRow(_ row: OnDemandRow, sweepingPaths: Bool) {
        lazyRows.onDemandNodes -= row.nodes
        freeTables(of: row, sweepingPaths: sweepingPaths)
    }

    private func freeTables(of row: OnDemandRow, sweepingPaths: Bool) {
        for recorded in row.actions {
            guard let position = actionsByID[recorded.identity], actions[position].closure == recorded.closure else { continue }
            keepRemovedAction(removeActiveAction(at: position))
        }
        for binding in row.bindings {
            if let bound = bindings[binding.id], bound.root == binding.root {
                heap.release(bound.root)
                bindings[binding.id] = nil
            }
            if bindingIDs[binding.key] == binding.id {
                bindingIDs.removeValue(forKey: binding.key)
            }
        }
        for entry in row.identities where identities[entry.key] == entry.identity {
            identities.removeValue(forKey: entry.key)
        }
        if sweepingPaths {
            lazyRows.releasedPaths.formUnion(row.paths)
        }
    }

    private func removeActiveAction(at position: Int) -> RecordedAction {
        let removed = actions[position]
        actionsByID.removeValue(forKey: removed.identity)
        let lastIndex = actions.count - 1
        if position != lastIndex {
            let moved = actions[lastIndex]
            actions[position] = moved
            actionsByID[moved.identity] = position
        }
        actions.removeLast()
        return removed
    }

    private func keepRemovedAction(_ action: RecordedAction) {
        if removedActions.count >= maximumRemovedActions {
            releaseRemovedActions()
        }
        removedActions.append(action)
    }

    public var leasedLazyRowCount: Int {
        lazyRows.leases.values.reduce(0) { $0 + $1.count }
    }

    public func holdsLazyRowLease(for key: LazyRowKey) -> Bool {
        lazyRows.leases.values.contains { $0[key] != nil }
    }

    public var lazyRowNodesBuiltOnDemand: Int {
        lazyRows.onDemandNodes
    }

    public var lazyRowNodesSinceRender: Int {
        lazyRows.nodesSinceRender
    }

    public func buildLazyRow(
        _ request: LazyRowRequest, allowingSteps allowance: Int, timedAfter untimedSteps: Int = .max, until deadline: ContinuousClock.Instant? = nil
    ) -> LazyRowBuild {
        guard let frame = beginLazyRowBuild(request, allowingSteps: allowance) else { return .refused }
        guard let deadline else { return finishLazyRowBuild(frame, status: run()) }
        var status = run(stepQuantum: max(untimedSteps, 1))
        while case .paused = status, ContinuousClock.now < deadline {
            status = run(stepQuantum: lazyRowTimeCheckSteps)
        }
        return finishLazyRowBuild(frame, status: status)
    }

    public func beginLazyRowBuild(_ request: LazyRowRequest, allowingSteps allowance: Int) -> LazyRowBuildFrame? {
        guard finished, let invoker = program.lazyRowInvoker, let site = lazyRows.sites[request.site],
              request.index >= 0, request.index < site.count, rowKey(site, at: request.index) == request.key,
              lazyRows.leases[request.site]?[request.key]?.generation == request.generation else {
            return nil
        }
        let frame = LazyRowBuildFrame(
            request: request, site: site, outerSteps: stepsUsed, outerTracking: writeTracking,
            outerNotesAreArmed: writeNotesAreArmed, outerSuspension: suspension,
            outerEnvironment: objects.environment, outerDepth: lazyRows.depth, firstStep: max(limits.maximumSteps - allowance, 0),
            outerGlobalRaw: program.lazyRowRestoredRawSlots.map { globalRaw[$0] }, outerGlobalRefs: retainedRestoredGlobalRefs()
        )
        writeTracking.isTracking = false
        writeNotesAreArmed = false
        objects.environment = environmentEntries(site.environment)
        lazyRows.depth = (lazyRows.siteDepths[request.site] ?? 0) + 1
        allowSteps(allowance)
        beginCall(function: invoker)
        currentViewPath = request.site
        retain(site.builder)
        replaceFirstReference(with: site.builder)
        writeRaw(request.index, at: 0)
        pendingRowGeneration = request.generation
        return frame
    }

    public func finishLazyRowBuild(_ frame: LazyRowBuildFrame, status: MachineStatus) -> LazyRowBuild {
        let request = frame.request
        pendingRowGeneration = 0
        let spent = stepsUsed - frame.firstStep
        let result: LazyRowBuild
        switch status {
        case .completed:
            let row = takeFirstReference()
            if lazyRows.leases[request.site]?[request.key]?.generation != request.generation {
                discardRowOfAnEndedLease()
                result = .refused
            } else if let node = readOnDemandLazyRow(row, site: frame.site, request: request) {
                lazyRows.leases[request.site]?[request.key]?.needsABatch = false
                lazyRows.leases[request.site]?[request.key]?.isDeferred = false
                result = .built(node, steps: spent)
            } else {
                result = .failed(MachineTrap(reason: viewTreeProblem ?? .viewTreeTooLarge, position: viewTreeProblemPosition), steps: spent)
            }
            heap.release(row)
        case .trapped(let trap):
            releaseStackReferences()
            keepPartialPaths(of: request)
            result = .failed(trap, steps: spent)
        case .paused, .suspended:
            releaseStackReferences()
            keepPartialPaths(of: request)
            result = .failed(MachineTrap(reason: .stepLimitExceeded, position: 0), steps: spent)
        }
        restoreGlobals(of: frame)
        lazyRows.depth = frame.outerDepth
        finished = true
        for entry in objects.environment {
            heap.release(entry.object)
        }
        objects.environment = frame.outerEnvironment
        currentViewPath = 0
        viewPathStack = []
        isBuildingRootView = false
        stepsUsed = frame.outerSteps
        writeTracking = frame.outerTracking
        writeNotesAreArmed = frame.outerNotesAreArmed
        suspension = frame.outerSuspension
        return result
    }

    public var lazyRowsWaitingForABatch: [LazyRowRequest] {
        var waiting: [LazyRowRequest] = []
        for (site, leases) in lazyRows.leases {
            for (key, lease) in leases where (lease.needsABatch || lease.isDeferred) && lease.hasALiveHolder
                && lazyRows.onDemandRows[site]?[key] == nil {
                waiting.append(LazyRowRequest(site: site, index: lease.index, key: key, generation: lease.generation))
            }
        }
        return waiting.sorted { ($0.site, $0.index) < ($1.site, $1.index) }
    }

    public func lazyRowBuiltSinceTheRender(_ request: LazyRowRequest) -> ViewNode? {
        guard lazyRows.leases[request.site]?[request.key]?.generation == request.generation,
              let row = lazyRows.onDemandRows[request.site]?[request.key], row.index == request.index, row.generation == request.generation else { return nil }
        return row.node
    }

    private func retainedRestoredGlobalRefs() -> [Ref] {
        program.lazyRowRestoredRefSlots.map { slot in
            let value = globalRefs[slot]
            retain(value)
            return value
        }
    }

    private func restoreGlobals(of frame: LazyRowBuildFrame) {
        for (slot, value) in zip(program.lazyRowRestoredRawSlots, frame.outerGlobalRaw) {
            globalRaw[slot] = value
        }
        for (slot, value) in zip(program.lazyRowRestoredRefSlots, frame.outerGlobalRefs) {
            heap.release(globalRefs[slot])
            globalRefs[slot] = value
        }
    }

    private func discardRowOfAnEndedLease() {
        lazyRows.releasedPaths.formUnion(visitedViewPaths)
        visitedViewPaths.removeAll()
    }

    private func keepPartialPaths(of request: LazyRowRequest) {
        lazyRows.partialPaths[request.site, default: [:]][request.key, default: []].formUnion(visitedViewPaths)
        visitedViewPaths.removeAll()
    }

    private func rowKey(_ site: LazySite, at index: Int) -> LazyRowKey {
        guard let keys = site.keys else { return .number(site.lower + index) }
        guard index < keys.count else { return .number(Int.min) }
        return keys.key(at: index)
    }

    private func environmentEntries(_ snapshot: Ref) -> [EnvironmentEntry] {
        guard let snapshot, snapshot.pointee.kind == .storage else { return [] }
        let storage = storagePointer(snapshot)
        let count = Int(min(storage.pointee.rawCount, storage.pointee.refCount))
        let storageRaw = storage.rawSlots
        let storageRefs = storage.refSlots
        return (0..<count).map { index in
            let object = storageRefs[index]
            retain(object)
            return EnvironmentEntry(key: storageRaw[index], object: object)
        }
    }
}

public enum LazyRowOutcome: Sendable {
    case built(ViewNode)
    case deferredUntilTheBatchEnds
    case deferredToTheNextTurn
    case waitingForABatch
    case unavailable
}

public struct LazyRowHandlers {
    public let owner: Int
    public let lease: @MainActor (Int, LazyRowKey, Int, LazyRowHolder) -> Int
    public let release: @MainActor (Int, LazyRowKey, Int, LazyRowHolder) -> Void
    public let build: @MainActor (LazyRowRequest) -> LazyRowOutcome
    public let completedBatches: @MainActor () -> Int
    public let takeDeferredDuringABatch: @MainActor () -> Bool
    public let splice: @MainActor (ViewNode) -> ViewNode

    public init(
        owner: Int,
        lease: @escaping @MainActor (Int, LazyRowKey, Int, LazyRowHolder) -> Int,
        release: @escaping @MainActor (Int, LazyRowKey, Int, LazyRowHolder) -> Void,
        build: @escaping @MainActor (LazyRowRequest) -> LazyRowOutcome,
        completedBatches: @escaping @MainActor () -> Int,
        takeDeferredDuringABatch: @escaping @MainActor () -> Bool,
        splice: @escaping @MainActor (ViewNode) -> ViewNode
    ) {
        self.owner = owner
        self.lease = lease
        self.release = release
        self.build = build
        self.completedBatches = completedBatches
        self.takeDeferredDuringABatch = takeDeferredDuringABatch
        self.splice = splice
    }
}

private func lazyRowCap(isListRow: Bool) -> Int {
    isListRow ? maximumLazyListRows : maximumLazyRows
}

extension Machine {
    @inline(never)
    func lazyRowsNode(_ storage: UnsafeMutablePointer<StorageObject>, depth: Int, nesting: ControlNesting) -> ViewNode? {
        guard storage.pointee.rawCount >= 6, storage.pointee.refCount >= 4 else {
            setViewTreeProblem(.invalidViewArgument)
            return nil
        }
        let raw = storage.rawSlots
        let refs = storage.refSlots
        let lower = raw[0]
        let count = raw[1]
        let site = raw[3]
        guard count >= 0, count <= lazyRowCap(isListRow: raw[4] == 1) else {
            setViewTreeProblem(.tooManyLazyRows)
            return nil
        }
        guard let rowsReference = refs[3], rowsReference.pointee.kind == .array, refs[1]?.pointee.kind == .storage else {
            setViewTreeProblem(.invalidViewArgument)
            return nil
        }
        let keys = lazyRowKeys(refs[0], count: count)
        guard enterIdentity(lazyRowsArgument) else { return nil }
        let place = identityPath[identityCount - 1]
        let array = arrayPointer(rowsReference)
        let outerFormRows = formRows
        let outerFormRowPosition = isFormRowPosition
        formRows = -1
        isFormRowPosition = false
        let rows = (0..<array.pointee.count).compactMap { viewNode(array.pointee.refs?[$0], depth: depth + 1, nesting: nesting) }
        formRows = outerFormRows
        isFormRowPosition = outerFormRowPosition
        leaveIdentity(1)
        guard treeProblem == nil else { return nil }
        var record = LazySite(
            lower: lower, count: count, keys: keys, place: place, depth: depth + 1, nesting: nesting,
            costlyNesting: costlyContainerNesting, unavailableNesting: unavailableViewNesting,
            builder: refs[1], environment: refs[2]
        )
        noteCaptures(of: &record, site: site, comparison: raw[5])
        recordLazySite(site, record)
        let keyArgument: ViewArgument? = keys.map { $0.isText ? .texts($0.texts) : .integers($0.numbers) }
        return ViewNode(
            api: lazyRowsViewAPI, arguments: [.int(lower), .int(count), .int(raw[2]), .int(site), keyArgument, .views(rows), .int(raw[4]), .int(record.captureVersion)]
        )
    }

    private func noteCaptures(of record: inout LazySite, site: Int, comparison: Int) {
        let snapshot = captureSnapshot(of: record.builder, comparison: comparison)
        record.captureSnapshot = snapshot
        guard let previous = lazyRows.sites[site] else { return }
        record.captureVersion = captureSnapshotsAreEqual(previous.captureSnapshot, snapshot) ? previous.captureVersion : previous.captureVersion &+ 1
    }

    @inline(never)
    func readOnDemandLazyRow(_ reference: Ref, site: LazySite, request: LazyRowRequest) -> ViewNode? {
        let previous = lazyRows.onDemandRows[request.site]?[request.key]
        let firstNode = lazyRows.nodesSinceRender + lazyRows.onDemandNodes - (previous?.nodes ?? 0)
        pendingActions = []
        pendingBindings = [:]
        pendingBindingIDs = [:]
        visitedIdentities.removeAll(keepingCapacity: true)
        identityPath.initialize(to: site.place)
        identityCount = 1
        viewNodeCount = firstNode
        costlyContainerNesting = site.costlyNesting
        unavailableViewNesting = site.unavailableNesting
        costlyContainerPeak = site.costlyNesting
        unavailableViewPeak = site.unavailableNesting
        formRows = -1
        isFormRowPosition = false
        let node = viewNode(reference, depth: site.depth, nesting: site.nesting)
        identityCount = 0
        costlyContainerNesting = 0
        unavailableViewNesting = 0
        let paths = visitedViewPaths
        visitedViewPaths.removeAll()
        guard let node, treeProblem == nil else {
            for action in pendingActions { heap.release(action.closure) }
            for binding in pendingBindings.values { heap.release(binding.root) }
            pendingActions = []
            pendingBindings = [:]
            pendingBindingIDs = [:]
            visitedIdentities.removeAll(keepingCapacity: true)
            return nil
        }
        if let previous {
            freeOnDemandRow(previous, sweepingPaths: false)
        }
        let row = OnDemandRow(
            node: node,
            index: request.index,
            generation: request.generation,
            nodes: viewNodeCount - firstNode,
            actions: pendingActions,
            bindings: pendingBindingIDs.map { (key: $0.key, id: $0.value, root: pendingBindings[$0.value]?.root) },
            identities: visitedIdentities.map { (key: $0.key, identity: $0.value) },
            paths: paths
        )
        mergeOnDemandTables()
        lazyRows.onDemandRows[request.site, default: [:]][request.key] = row
        lazyRows.onDemandNodes += row.nodes
        return node
    }

    private func mergeOnDemandTables() {
        for action in pendingActions {
            if let position = actionsByID[action.identity] {
                keepRemovedAction(actions[position])
                actions[position] = action
            } else {
                actionsByID[action.identity] = actions.count
                actions.append(action)
            }
        }
        for (id, binding) in pendingBindings {
            if let replaced = bindings[id] { heap.release(replaced.root) }
            bindings[id] = binding
        }
        for (key, id) in pendingBindingIDs {
            bindingIDs[key] = id
        }
        for (key, identity) in visitedIdentities {
            identities[key] = identity
        }
        pendingActions = []
        pendingBindings = [:]
        pendingBindingIDs = [:]
        visitedIdentities.removeAll(keepingCapacity: true)
    }
}
