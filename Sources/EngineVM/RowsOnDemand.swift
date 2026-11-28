import EngineBytecode

public enum LazyRowKey: Hashable, Sendable {
    case number(Int)
    case text(String)
}

public struct LazyRowRequest: Hashable, Sendable {
    public let site: Int
    public let index: Int
    public let key: LazyRowKey
    public let generation: Int

    public init(site: Int, index: Int, key: LazyRowKey, generation: Int) {
        self.site = site
        self.index = index
        self.key = key
        self.generation = generation
    }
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
}

struct LazyLease {
    let generation: Int
    var index: Int
}

struct LazyRowState {
    var sites: [Int: LazySite] = [:]
    var leases: [Int: [LazyRowKey: LazyLease]] = [:]
    var duplicateChecks: [Int: (keys: LazyRowKeys, hasDuplicates: Bool)] = [:]
    var nextGeneration = 1
    var nodesSinceRender = 0
}

private let lazyEnvironmentFunction: Int32 = -7
private let lazyRowsArgument = 7

extension Machine {
    func performLazyRowOperation(_ operation: LibraryOperation, _ registers: LibraryRegisters) -> TrapReason? {
        switch operation {
        case .lazyRowSite:
            registers.resultRaw[0] = currentViewPath
            heap.release(registers.resultRefs[0])
            registers.resultRefs[0] = environmentSnapshot()
        case .lazyRowGeneration:
            if registers.raw[0] < 0 {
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
        for (index, entry) in entries.enumerated() {
            storage.pointee.raw[index] = entry.key
            retain(entry.object)
            storage.pointee.refs[index] = entry.object
        }
        return snapshot
    }

    private func leasedRows(_ registers: LibraryRegisters) -> TrapReason? {
        let site = registers.raw[0]
        let lower = registers.raw[1]
        let count = registers.raw[2]
        let isText = registers.raw[3] != 0
        guard count <= maximumLazyRows else { return .tooManyLazyRows }
        let keys = lazyRowKeys(registers.refs[0], count: count, isText: isText)
        var pairs: [Int] = []
        if let keys, hasDuplicateKeys(keys, site: site) {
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
    }

    func sweepLazySites(keeping visited: Set<Int>) {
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

    public func leaseLazyRow(site: Int, key: LazyRowKey, index: Int) -> Int {
        let generation = lazyRows.nextGeneration
        lazyRows.nextGeneration += 1
        lazyRows.leases[site, default: [:]][key] = LazyLease(generation: generation, index: index)
        return generation
    }

    public func releaseLazyRow(site: Int, key: LazyRowKey, generation: Int) {
        guard lazyRows.leases[site]?[key]?.generation == generation else { return }
        lazyRows.leases[site]?[key] = nil
        if lazyRows.leases[site]?.isEmpty == true {
            lazyRows.leases[site] = nil
        }
    }

    public var leasedLazyRowCount: Int {
        lazyRows.leases.values.reduce(0) { $0 + $1.count }
    }

    public var lazyRowNodesSinceRender: Int {
        lazyRows.nodesSinceRender
    }

    public func buildLazyRow(_ request: LazyRowRequest, allowingSteps allowance: Int) -> LazyRowBuild {
        guard finished, let invoker = program.lazyRowInvoker, let site = lazyRows.sites[request.site],
              request.index >= 0, request.index < site.count, rowKey(site, at: request.index) == request.key,
              lazyRows.leases[request.site]?[request.key]?.generation == request.generation else {
            return .refused
        }
        let outerSteps = stepsUsed
        let outerTracking = writeTracking
        let outerNotesAreArmed = writeNotesAreArmed
        let outerSuspension = suspension
        let outerEnvironment = objects.environment
        writeTracking.isTracking = false
        writeNotesAreArmed = false
        objects.environment = environmentEntries(site.environment)
        allowSteps(allowance)
        let firstStep = stepsUsed
        beginCall(function: invoker)
        currentViewPath = request.site
        retain(site.builder)
        replaceFirstReference(with: site.builder)
        writeRaw(request.index, at: 0)
        pendingRowGeneration = request.generation
        let status = run()
        pendingRowGeneration = 0
        let spent = stepsUsed - firstStep
        let result: LazyRowBuild
        switch status {
        case .completed:
            let row = takeFirstReference()
            if let node = readOnDemandLazyRow(row, site: site) {
                result = .built(node, steps: spent)
            } else {
                result = .failed(MachineTrap(reason: viewTreeProblem ?? .viewTreeTooLarge, position: viewTreeProblemPosition), steps: spent)
            }
            heap.release(row)
        case .trapped(let trap):
            releaseStackReferences()
            result = .failed(trap, steps: spent)
        case .paused, .suspended:
            releaseStackReferences()
            result = .failed(MachineTrap(reason: .lazyRowTooSlow, position: 0), steps: spent)
        }
        finished = true
        for entry in objects.environment {
            heap.release(entry.object)
        }
        objects.environment = outerEnvironment
        currentViewPath = 0
        viewPathStack = []
        isBuildingRootView = false
        stepsUsed = outerSteps
        writeTracking = outerTracking
        writeNotesAreArmed = outerNotesAreArmed
        suspension = outerSuspension
        return result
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
        return (0..<count).map { index in
            let object = storage.pointee.refs[index]
            retain(object)
            return EnvironmentEntry(key: storage.pointee.raw[index], object: object)
        }
    }
}

public enum LazyRowOutcome: Sendable {
    case built(ViewNode)
    case deferredUntilTheBatchEnds
    case deferredToTheNextTurn
    case unavailable
}

public struct LazyRowHandlers {
    public let lease: @MainActor (Int, LazyRowKey, Int) -> Int
    public let release: @MainActor (Int, LazyRowKey, Int) -> Void
    public let build: @MainActor (LazyRowRequest) -> LazyRowOutcome
    public let completedBatches: @MainActor () -> Int
    public let takeDeferredDuringABatch: @MainActor () -> Bool

    public init(
        lease: @escaping @MainActor (Int, LazyRowKey, Int) -> Int,
        release: @escaping @MainActor (Int, LazyRowKey, Int) -> Void,
        build: @escaping @MainActor (LazyRowRequest) -> LazyRowOutcome,
        completedBatches: @escaping @MainActor () -> Int,
        takeDeferredDuringABatch: @escaping @MainActor () -> Bool
    ) {
        self.lease = lease
        self.release = release
        self.build = build
        self.completedBatches = completedBatches
        self.takeDeferredDuringABatch = takeDeferredDuringABatch
    }
}

extension Machine {
    @inline(never)
    func lazyRowsNode(_ storage: UnsafeMutablePointer<StorageObject>, depth: Int, nesting: ControlNesting) -> ViewNode? {
        let raw = storage.pointee.raw
        let refs = storage.pointee.refs
        let lower = raw[0]
        let count = raw[1]
        let site = raw[3]
        guard count >= 0, count <= maximumLazyRows else {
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
        let rows = (0..<array.pointee.count).compactMap { viewNode(array.pointee.refs?[$0], depth: depth + 1, nesting: nesting) }
        leaveIdentity(1)
        guard treeProblem == nil else { return nil }
        recordLazySite(site, LazySite(
            lower: lower, count: count, keys: keys, place: place, depth: depth + 1, nesting: nesting,
            costlyNesting: costlyContainerNesting, unavailableNesting: unavailableViewNesting,
            builder: refs[1], environment: refs[2]
        ))
        let keyArgument: ViewArgument? = keys.map { $0.isText ? .texts($0.texts) : .integers($0.numbers) }
        return ViewNode(api: lazyRowsViewAPI, arguments: [.int(lower), .int(count), .int(raw[2]), .int(site), keyArgument, .views(rows)])
    }

    @inline(never)
    func readOnDemandLazyRow(_ reference: Ref, site: LazySite) -> ViewNode? {
        pendingActions = []
        pendingBindings = [:]
        pendingBindingIDs = [:]
        visitedIdentities.removeAll(keepingCapacity: true)
        identityPath.initialize(to: site.place)
        identityCount = 1
        viewNodeCount = lazyRows.nodesSinceRender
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
        lazyRows.nodesSinceRender = viewNodeCount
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
        mergeOnDemandTables()
        return node
    }

    private func mergeOnDemandTables() {
        let fresh = Set(pendingActions.map(\.identity))
        if !fresh.isEmpty, actions.contains(where: { fresh.contains($0.identity) }) {
            removedActions += actions.filter { fresh.contains($0.identity) }
            actions.removeAll { fresh.contains($0.identity) }
        }
        actions += pendingActions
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
