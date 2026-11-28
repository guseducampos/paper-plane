import EngineBytecode

public struct ResourceLimits: Sendable {
    public var maximumSteps: Int
    public var maximumCallDepth: Int
    public var maximumHeapBytes: Int

    public init(maximumSteps: Int = 2_000_000_000, maximumCallDepth: Int = 100_000, maximumHeapBytes: Int = 1 << 30) {
        self.maximumSteps = maximumSteps
        self.maximumCallDepth = maximumCallDepth
        self.maximumHeapBytes = maximumHeapBytes
    }
}

public struct MachineTrap: Sendable, Equatable {
    public let reason: TrapReason
    public let position: Int32
    public let detail: String?

    public init(reason: TrapReason, position: Int32, detail: String? = nil) {
        self.reason = reason
        self.position = position
        self.detail = detail
    }

    public var message: String {
        detail ?? reason.message
    }
}

public enum MachineStatus: Sendable, Equatable {
    case completed
    case paused
    case suspended
    case trapped(MachineTrap)
}

private let maximumViewNumber = 1e9
private let maximumViewDateSeconds = 1e12
private let maximumViewDepth = 130
private let maximumViewNodes = 20_000

struct ViewPathKey: Hashable {
    let parent: Int
    let site: Int
}

struct ViewStateKey: Hashable {
    let path: Int
    let index: Int
}

struct CallFrame {
    var function: Int32
    var returnOffset: Int32
    var rawBase: Int
    var refBase: Int
}

struct LoadedFunction {
    let code: UnsafeMutablePointer<Instruction>
    let rawSlots: Int
    let refSlots: Int
    let captureRawStart: Int
    let captureRefStart: Int
    let selfClosureSlot: Int?
}

public final class Machine {
    let program: Program
    let limits: ResourceLimits
#if DEBUG
    var heap: Heap
    var writeTracking = WriteTracking()
#else
    private let heapPointer: UnsafeMutablePointer<Heap>
    private let writeTrackingPointer: UnsafeMutablePointer<WriteTracking>
#endif

    private let functions: UnsafeMutablePointer<LoadedFunction>
    private let rawConstants: UnsafeMutablePointer<Int>
    private let stringConstants: UnsafeMutablePointer<Ref>
    private let globalRaw: UnsafeMutablePointer<Int>
    private let globalRefs: UnsafeMutablePointer<Ref>
    private let globalCount: (raw: Int, ref: Int)
    private let globalAccess: UnsafeMutablePointer<Bool>
    private let globalInitialized: UnsafeMutablePointer<Bool>

    private var rawStack: UnsafeMutablePointer<Int>
    private var refStack: UnsafeMutablePointer<Ref>
    private var rawCapacity: Int
    private var refCapacity: Int
    private var frames: UnsafeMutablePointer<CallFrame>
    private var frameCapacity: Int
    private var depth = 0
    private var savedOffset = 0
    var finished = false
    var stepsUsed = 0
    private var outputBytes = 0
    private var actions: [RecordedAction] = []
    private var removedActions: [RecordedAction] = []
    var intermediate = IntermediateActions()
    private var isReadingIntermediateTree = false
    private var readsChangeCallback = false
#if DEBUG
    private var pendingActions: [RecordedAction] = []
    private var identities: [Int: Int] = [:]
    private var visitedIdentities: [Int: Int] = [:]
    private var pendingBindings: [Int: BoundState] = [:]
    private var bindingIDs: [BindingKey: Int] = [:]
    private var pendingBindingIDs: [BindingKey: Int] = [:]
    private var viewPaths: [ViewPathKey: Int] = [:]
    private var elementPaths: [ElementPathKey: Int] = [:]
    private var viewStates: [ViewStateKey: Ref] = [:]
    private var visitedViewPaths: Set<Int> = []
    var viewPathStack: [Int] = []
#else
    private let pendingActionsStorage = UncheckedStorage<[RecordedAction]>([])
    private let identitiesStorage = UncheckedStorage<[Int: Int]>([:])
    private let visitedIdentitiesStorage = UncheckedStorage<[Int: Int]>([:])
    private let pendingBindingsStorage = UncheckedStorage<[Int: BoundState]>([:])
    private let bindingIDsStorage = UncheckedStorage<[BindingKey: Int]>([:])
    private let pendingBindingIDsStorage = UncheckedStorage<[BindingKey: Int]>([:])
    private let viewPathsStorage = UncheckedStorage<[ViewPathKey: Int]>([:])
    private let elementPathsStorage = UncheckedStorage<[ElementPathKey: Int]>([:])
    private let viewStatesStorage = UncheckedStorage<[ViewStateKey: Ref]>([:])
    private let visitedViewPathsStorage = UncheckedStorage<Set<Int>>([])
    private let viewPathStackStorage = UncheckedStorage<[Int]>([])
#endif
    var writeNotesAreArmed = false
    var sliceCharge = 0
    var shapeInputWords = 0
    private var geometryReaderCount = 0
    private let maximumRemovedActions = 4096
    private var nextIdentity = 1
    private let identityPath = UnsafeMutablePointer<UInt64>.allocate(capacity: maximumIdentityLevels)
    private var identityCount = 0
    private var bindings: [Int: BoundState] = [:]
    private var nextBindingID = 0
    private var viewNodeCount = 0
    private var costlyContainerNesting = 0
    private var unavailableViewNesting = 0
    private var costlyContainerPeak = 0
    private var drawnPathNumbers = 0
    private var unavailableViewPeak = 0
    private var formRows = -1
    private var isFormRowPosition = false
    var isBuildingRootView = false
    var currentViewPath = 0
    private var nextViewPath = 1
    private var treeProblem: TrapReason?
    private var treeProblemPosition: Int32 = 0
    private var readingViewPosition: Int32 = 0
    var tasks: [Int: TaskRecord] = [:]
    var nextTaskID = 1
    public internal(set) var currentTask: Int?
    var createdTasks: [Int] = []
    var cancelledTasks: [Int] = []
    var suspension = Suspension(nanoseconds: 0, resultRegister: 0)
    var network = NetworkState()
    var objects = ObjectState()
    var timers = TimerState()
    var lazyRows = LazyRowState()
    var pendingRowGeneration = 0

    public private(set) var output = ""

    public init(program: Program, limits: ResourceLimits = ResourceLimits()) {
        self.program = program
        self.limits = limits
        var startingHeap = Heap(maximumBytes: limits.maximumHeapBytes)

        functions = .allocate(capacity: max(program.functions.count, 1))
        for (index, function) in program.functions.enumerated() {
            let code = UnsafeMutablePointer<Instruction>.allocate(capacity: max(function.code.count, 1))
            code.initialize(from: function.code, count: function.code.count)
            (functions + index).initialize(
                to: LoadedFunction(
                    code: code,
                    rawSlots: function.rawSlots,
                    refSlots: function.refSlots,
                    captureRawStart: function.captureRawStart,
                    captureRefStart: function.captureRefStart,
                    selfClosureSlot: function.selfClosureSlot
                )
            )
        }

        rawConstants = .allocate(capacity: max(program.rawConstants.count, 1))
        rawConstants.initialize(from: program.rawConstants, count: program.rawConstants.count)

        stringConstants = .allocate(capacity: max(program.strings.count, 1))
        for (index, string) in program.strings.enumerated() {
            (stringConstants + index).initialize(to: startingHeap.makeString(string))
        }
#if DEBUG
        heap = startingHeap
#else
        heapPointer = .allocate(capacity: 1)
        heapPointer.initialize(to: startingHeap)
        writeTrackingPointer = .allocate(capacity: 1)
        writeTrackingPointer.initialize(to: WriteTracking())
#endif

        globalCount = (program.globalRawSlots, program.globalRefSlots)
        globalRaw = .allocate(capacity: max(program.globalRawSlots, 1))
        globalRaw.initialize(repeating: 0, count: max(program.globalRawSlots, 1))
        globalRefs = .allocate(capacity: max(program.globalRefSlots, 1))
        globalRefs.initialize(repeating: nil, count: max(program.globalRefSlots, 1))
        globalAccess = .allocate(capacity: max(program.globalVariables, 1))
        globalAccess.initialize(repeating: false, count: max(program.globalVariables, 1))
        globalInitialized = .allocate(capacity: max(program.globalVariables, 1))
        globalInitialized.initialize(repeating: false, count: max(program.globalVariables, 1))

        rawCapacity = 4096
        refCapacity = 4096
        rawStack = .allocate(capacity: rawCapacity)
        rawStack.initialize(repeating: 0, count: rawCapacity)
        refStack = .allocate(capacity: refCapacity)
        refStack.initialize(repeating: nil, count: refCapacity)
        frameCapacity = 256
        frames = .allocate(capacity: frameCapacity)
        frames.initialize(to: CallFrame(function: Int32(program.entry), returnOffset: 0, rawBase: 0, refBase: 0))
        heap.chargedBytes = (rawCapacity + refCapacity) * MemoryLayout<Int>.size
        ensureStack(raw: functions[program.entry].rawSlots, ref: functions[program.entry].refSlots)
    }

    deinit {
        releaseAllValues()
        for index in 0..<program.functions.count {
            functions[index].code.deallocate()
        }
        functions.deallocate()
        rawConstants.deallocate()
        stringConstants.deallocate()
        globalRaw.deallocate()
        globalRefs.deallocate()
        globalAccess.deallocate()
        globalInitialized.deallocate()
        identityPath.deallocate()
        rawStack.deallocate()
        refStack.deallocate()
        frames.deallocate()
#if !DEBUG
        heapPointer.deinitialize(count: 1)
        heapPointer.deallocate()
        writeTrackingPointer.deinitialize(count: 1)
        writeTrackingPointer.deallocate()
#endif
    }

#if !DEBUG
    var heap: Heap {
        unsafeAddress { UnsafePointer(heapPointer) }
        unsafeMutableAddress { heapPointer }
    }

    var writeTracking: WriteTracking {
        unsafeAddress { UnsafePointer(writeTrackingPointer) }
        unsafeMutableAddress { writeTrackingPointer }
    }

    private var pendingActions: [RecordedAction] {
        unsafeAddress { UnsafePointer(pendingActionsStorage.pointer) }
        unsafeMutableAddress { pendingActionsStorage.pointer }
    }

    private var identities: [Int: Int] {
        unsafeAddress { UnsafePointer(identitiesStorage.pointer) }
        unsafeMutableAddress { identitiesStorage.pointer }
    }

    private var visitedIdentities: [Int: Int] {
        unsafeAddress { UnsafePointer(visitedIdentitiesStorage.pointer) }
        unsafeMutableAddress { visitedIdentitiesStorage.pointer }
    }

    private var pendingBindings: [Int: BoundState] {
        unsafeAddress { UnsafePointer(pendingBindingsStorage.pointer) }
        unsafeMutableAddress { pendingBindingsStorage.pointer }
    }

    private var bindingIDs: [BindingKey: Int] {
        unsafeAddress { UnsafePointer(bindingIDsStorage.pointer) }
        unsafeMutableAddress { bindingIDsStorage.pointer }
    }

    private var pendingBindingIDs: [BindingKey: Int] {
        unsafeAddress { UnsafePointer(pendingBindingIDsStorage.pointer) }
        unsafeMutableAddress { pendingBindingIDsStorage.pointer }
    }

    private var viewPaths: [ViewPathKey: Int] {
        unsafeAddress { UnsafePointer(viewPathsStorage.pointer) }
        unsafeMutableAddress { viewPathsStorage.pointer }
    }

    private var elementPaths: [ElementPathKey: Int] {
        unsafeAddress { UnsafePointer(elementPathsStorage.pointer) }
        unsafeMutableAddress { elementPathsStorage.pointer }
    }

    private var viewStates: [ViewStateKey: Ref] {
        unsafeAddress { UnsafePointer(viewStatesStorage.pointer) }
        unsafeMutableAddress { viewStatesStorage.pointer }
    }

    private var visitedViewPaths: Set<Int> {
        unsafeAddress { UnsafePointer(visitedViewPathsStorage.pointer) }
        unsafeMutableAddress { visitedViewPathsStorage.pointer }
    }

    var viewPathStack: [Int] {
        unsafeAddress { UnsafePointer(viewPathStackStorage.pointer) }
        unsafeMutableAddress { viewPathStackStorage.pointer }
    }
#endif

    public var viewTreeProblem: TrapReason? {
        treeProblem
    }

    public var viewTreeProblemPosition: Int32 {
        treeProblemPosition
    }

    public var heapStatistics: HeapStatistics {
        heap.statistics
    }

    public func releaseAllValues() {
        releaseActions()
        releaseRemovedActions()
        releaseAllIntermediateActions()
        releaseWriteLog()
        releaseTasks()
        releaseLazySites()
        for reference in viewStates.values {
            heap.release(reference)
        }
        viewStates = [:]
        for index in 0..<refCapacity {
            heap.release(refStack[index])
            refStack[index] = nil
        }
        for index in 0..<globalCount.ref {
            heap.release(globalRefs[index])
            globalRefs[index] = nil
        }
        for index in 0..<program.strings.count {
            heap.release(stringConstants[index])
            stringConstants[index] = nil
        }
        releaseEnvironment()
        heap.releaseObjectCycles()
    }

    public func takeOutput() -> String {
        defer {
            output = ""
            outputBytes = 0
        }
        return output
    }

    public var rootViewFunction: Int? {
        program.rootView
    }

    public var rootSetupFunction: Int? {
        program.rootSetup
    }

    public func beginCall(function: Int) {
        currentViewPath = 0
        viewPathStack = []
        isBuildingRootView = function == program.rootView
        frames[0] = CallFrame(function: Int32(function), returnOffset: 0, rawBase: 0, refBase: 0)
        depth = 0
        savedOffset = 0
        finished = false
        ensureStack(raw: functions[function].rawSlots, ref: functions[function].refSlots)
    }

    public func takeIntermediateViewResult() -> ViewNode? {
        isReadingIntermediateTree = true
        defer { isReadingIntermediateTree = false }
        return takeViewResult()
    }

    public func takeViewResult() -> ViewNode? {
        let result = refStack[0]
        refStack[0] = nil
        defer { heap.release(result) }
        pendingActions = []
        pendingBindings = [:]
        pendingBindingIDs = [:]
        visitedIdentities.removeAll(keepingCapacity: true)
        identityCount = 0
        viewNodeCount = 0
        costlyContainerNesting = 0
        unavailableViewNesting = 0
        costlyContainerPeak = 0
        unavailableViewPeak = 0
        drawnPathNumbers = 0
        shapeInputWords = 0
        geometryReaderCount = 0
        formRows = -1
        isFormRowPosition = false
        timers.pendingReceivers = []
        pendingRowGeneration = 0
        let node = viewNode(result, depth: 0, nesting: .none)
        publishTimerReceivers()
        if isReadingIntermediateTree {
            keepIntermediateTables()
            return node
        }
        lazyRows.nodesSinceRender = viewNodeCount
        keepRemovedActions()
        releaseActions()
        sweepViewState()
        actions = pendingActions
        if hasIntermediateActionsOfThisBatch {
            removedActions += takeLifecycleActionsOfThisBatch(keepingOnly: Set(actions.map(\.identity)))
            capIntermediateActions()
        }
        swap(&identities, &visitedIdentities)
        visitedIdentities.removeAll(keepingCapacity: true)
        bindings = pendingBindings
        bindingIDs = pendingBindingIDs
        pendingActions = []
        pendingBindings = [:]
        pendingBindingIDs = [:]
        return node
    }

    private func sweepViewState() {
        let visited = visitedViewPaths
        let isKept: (ViewStateKey) -> Bool = { $0.path == 0 || visited.contains($0.path) }
        for (key, reference) in viewStates where !isKept(key) {
            heap.release(reference)
        }
        viewStates = viewStates.filter { isKept($0.key) }
        viewPaths = viewPaths.filter { visited.contains($0.value) }
        elementPaths = elementPaths.filter { visited.contains($0.value) }
        sweepLazySites(keeping: visited)
        visitedViewPaths = []
    }

    @inline(never)
    private func lazyRowsNode(_ storage: UnsafeMutablePointer<StorageObject>, depth: Int, nesting: ControlNesting) -> ViewNode? {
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

    @inline(never)
    private func enterView(site: Int) -> Bool {
        guard visitedViewPaths.count < maximumViewNodes else { return false }
        viewPathStack.append(currentViewPath)
        let key = ViewPathKey(parent: currentViewPath, site: site)
        if let path = viewPaths[key] {
            currentViewPath = path
        } else {
            viewPaths[key] = nextViewPath
            currentViewPath = nextViewPath
            nextViewPath += 1
        }
        visitedViewPaths.insert(currentViewPath)
        return true
    }

    @inline(never)
    private func enterElement(isText: Bool, register: Int, raw: UnsafeMutablePointer<Int>, refs: UnsafeMutablePointer<Ref>) -> Bool {
        guard visitedViewPaths.count < maximumViewNodes else { return false }
        let element: ElementKey = isText ? .text(stringValue(refs[register])) : .number(raw[register])
        viewPathStack.append(currentViewPath)
        let key = ElementPathKey(parent: currentViewPath, element: element, generation: pendingRowGeneration)
        pendingRowGeneration = 0
        if let path = elementPaths[key] {
            currentViewPath = path
        } else {
            elementPaths[key] = nextViewPath
            currentViewPath = nextViewPath
            nextViewPath += 1
        }
        visitedViewPaths.insert(currentViewPath)
        return true
    }

    @inline(never)
    private func exitView() {
        currentViewPath = viewPathStack.popLast() ?? 0
    }

    @inline(never)
    private func loadViewState(index: Int, target: UnsafeMutablePointer<Ref>) -> Bool {
        guard let state = viewStates[ViewStateKey(path: currentViewPath, index: index)] else { return false }
        retain(state)
        heap.release(target.pointee)
        target.pointee = state
        return true
    }

    @inline(never)
    private func storeViewState(index: Int, _ reference: Ref) {
        retain(reference)
        viewStates[ViewStateKey(path: currentViewPath, index: index)] = reference
    }

    public func releaseRemovedActions() {
        for action in removedActions {
            heap.release(action.closure)
        }
        removedActions = []
    }

    @inline(never)
    private func keepIntermediateTables() {
        keepIntermediateActions(pendingActions)
        for binding in pendingBindings.values {
            heap.release(binding.root)
        }
        visitedViewPaths = []
        visitedIdentities.removeAll(keepingCapacity: true)
        pendingActions = []
        pendingBindings = [:]
        pendingBindingIDs = [:]
    }

    @inline(never)
    private func keepRemovedActions() {
        if removedActions.count > maximumRemovedActions {
            releaseRemovedActions()
        }
        let isSamePlaces = actions.count == pendingActions.count && zip(actions, pendingActions).allSatisfy { $0.identity == $1.identity }
        guard !isSamePlaces else { return }
        let kept = Set(pendingActions.map(\.identity))
        for action in actions where !kept.contains(action.identity) {
            retain(action.closure)
            removedActions.append(action)
        }
    }

    private func releaseActions() {
        for action in actions {
            heap.release(action.closure)
        }
        actions = []
        for binding in bindings.values {
            heap.release(binding.root)
        }
        bindings = [:]
        bindingIDs = [:]
    }

    public func writeBinding(_ index: Int, _ value: ViewArgument) -> BindingWrite {
        guard let binding = bindings[index] else { return .ignored }
        return writeLeaf(binding, value)
    }

    public func beginAction(_ index: Int, allowingSteps steps: Int, afterRemoval: Bool = false) -> Bool {
        let recorded = actions.first(where: { $0.identity == index }) ?? (afterRemoval ? removedAction(index) : nil)
        guard let invoker = program.actionInvoker, recorded?.isShape == false, let action = recorded?.closure else {
            return false
        }
        allowSteps(steps)
        beginCall(function: invoker)
        retain(action)
        heap.release(refStack[0])
        refStack[0] = action
        return true
    }

    public func hasAction(_ index: Int) -> Bool {
        actions.contains { $0.identity == index }
    }

    public func allowSteps(_ steps: Int) {
        stepsUsed = max(limits.maximumSteps - steps, 0)
    }

    @inline(never)
    private func makeView(
        layoutIndex: Int,
        target: UnsafeMutablePointer<Ref>,
        raw: UnsafeMutablePointer<Int>,
        refs: UnsafeMutablePointer<Ref>
    ) -> Bool {
        let kinds = program.viewLayouts[layoutIndex].arguments
        let api = program.viewLayouts[layoutIndex].api
        let checksEveryNumber = api >= 0 || api == plottableViewAPI || api == closedRangeViewAPI || api == axisViewAPI || api == shapeTransformViewAPI || api == strokeStyleViewAPI
        let checksBadgeOnly = api == tabItemViewAPI
        var isValid = true
        var nextRaw = 0
        for (position, kind) in kinds.enumerated() where isRawViewArgument(kind) {
            let isChecked = checksEveryNumber || (checksBadgeOnly && position == tabBadgeArgument)
            let value = Double(bitPattern: UInt64(bitPattern: Int64(raw[nextRaw])))
            if isChecked, kind == .double, !(abs(value) <= maximumViewNumber) {
                isValid = false
            }
            if isChecked, kind == .int, Double(raw[nextRaw]).magnitude > maximumViewNumber {
                isValid = false
            }
            if kind == .date, !(abs(value) <= maximumViewDateSeconds) {
                isValid = false
            }
            nextRaw += 1
        }
        let rawCount = kinds.reduce(0) { $0 + (isRawViewArgument($1) ? 1 : 0) }
        let refCount = kinds.reduce(0) { $0 + (isRefViewArgument($1) ? 1 : 0) }
        let view = heap.makeStorage(function: Int32(layoutIndex), rawCount: rawCount, refCount: refCount)
        let storage = storagePointer(view)
        for index in 0..<rawCount {
            storage.pointee.raw[index] = raw[index]
        }
        for index in 0..<refCount {
            let value = refs[index]
            retain(value)
            storage.pointee.refs[index] = value
        }
        heap.release(target.pointee)
        target.pointee = view
        return isValid
    }

    private func viewNode(_ reference: Ref, depth: Int, nesting: ControlNesting) -> ViewNode? {
        guard reference != nil, treeProblem == nil else { return nil }
        viewNodeCount += 1
        guard depth < maximumViewDepth, viewNodeCount <= maximumViewNodes else {
            setViewTreeProblem(.viewTreeTooLarge)
            return nil
        }
        guard reference.unsafelyUnwrapped.pointee.kind == .storage else {
            setViewTreeProblem(.invalidViewArgument)
            return nil
        }
        let storage = storagePointer(reference)
        let layoutIndex = Int(storage.pointee.function)
        guard program.viewLayouts.indices.contains(layoutIndex) else {
            setViewTreeProblem(.invalidViewArgument)
            return nil
        }
        let layout = program.viewLayouts[layoutIndex]
        let outerPosition = readingViewPosition
        if layout.position != 0 { readingViewPosition = layout.position }
        defer { readingViewPosition = outerPosition }
        let childNesting = nesting.entering(layout.api, isControl: program.buttonAPIs.contains(layout.api))
        if childNesting == .refused {
            setViewTreeProblem(.nestedButton)
            return nil
        }
        let isCostly = program.costlyViewAPIs.contains(layout.api)
        if isCostly, !enterCostlyContainer() || !countGeometryReader(layout.api) {
            return nil
        }
        defer { if isCostly { costlyContainerNesting -= 1 } }
        let isUnavailableView = program.unavailableViewAPIs.contains(layout.api)
        if isUnavailableView, !enterUnavailableView() {
            return nil
        }
        defer { if isUnavailableView { unavailableViewNesting -= 1 } }
        let outerFormRows = formRows
        let outerFormRowPosition = isFormRowPosition
        let isForm = isCostly && layout.api >= 0
        if isForm { formRows = 0 }
        defer {
            if isCostly { formRows = outerFormRows }
            isFormRowPosition = outerFormRowPosition
        }
        guard let rowRole = formRowRole(layout, isForm: isForm) else {
            return nil
        }
        let isConditional = layout.api == conditionalViewAPI && layout.arguments.first == .int
        var entered = enterIdentity(layout.api) ? 1 : 0
        if isConditional, enterIdentity(storage.pointee.raw[0]) {
            entered += 1
        }
        if layout.api == forEachElementAPI, let key = layout.arguments.first, enterIdentity(elementStep(key, storage)) {
            entered += 1
        }
        let keyedRows = layout.api == forEachViewAPI
        defer { leaveIdentity(entered) }
        if layout.api == lazyRowsViewAPI {
            return lazyRowsNode(storage, depth: depth, nesting: childNesting)
        }
        var styleNesting = layout.api == customLabelStyleViewAPI || layout.api == customButtonStyleViewAPI ? beginStyleNesting() : nil
        var nextRaw = 0
        var nextRef = 0
        let arguments = layout.arguments.enumerated().map { position, kind -> ViewArgument? in
            if position == 1, styleNesting != nil { finishStyleReceiver(&styleNesting) }
            guard let kind else { return nil }
            isFormRowPosition = rowRole.placesRows(atArgument: position)
            if isRawViewArgument(kind) {
                defer { nextRaw += 1 }
                return viewArgument(kind, raw: storage.pointee.raw[nextRaw])
            }
            defer { nextRef += 1 }
            if isBindingViewArgument(kind) {
                return boundArgument(storage.pointee.refs[nextRef], kind: kind, place: bindingPlace(position))
            }
            let entered = canHoldAction(kind) && enterIdentity(position)
            defer { if entered { leaveIdentity(1) } }
            readsChangeCallback = isReadingIntermediateTree && kind == .action && layout.api == changeObserverViewAPI
            defer { readsChangeCallback = false }
            return viewArgument(kind, reference: storage.pointee.refs[nextRef], depth: depth + 1, nesting: childNesting, keyedRows: keyedRows)
        }
        if let styleNesting, !finishStyleNesting(styleNesting) {
            return nil
        }
        if layout.api == strokeStyleViewAPI, !hasDrawableDash(arguments) {
            return nil
        }
        if layout.api == customShapeViewAPI {
            return customShapeNode(arguments, closure: storage.pointee.refs[0])
        }
        if layout.api == timerReceiverViewAPI {
            recordTimerReceiver(arguments)
        }
        return ViewNode(api: layout.api, arguments: arguments)
    }

    @inline(never)
    private func hasDrawableDash(_ arguments: [ViewArgument?]) -> Bool {
        guard treeProblem == nil else { return false }
        guard arguments.indices.contains(strokeStyleDashArgument), case .numbers(let dash)? = arguments[strokeStyleDashArgument],
              dash.count <= maximumDashCount else {
            setViewTreeProblem(.pathTooLarge)
            return false
        }
        return true
    }

    @inline(never)
    private func pathNumbers(_ reference: Ref) -> ViewArgument? {
        guard reference != nil else { return viewTreeFailure(.invalidViewArgument) }
        let array = arrayPointer(reference)
        let count = array.pointee.count
        drawnPathNumbers += count
        guard drawnPathNumbers <= maximumDrawnPathNumbers else { return viewTreeFailure(.pathTooLarge) }
        guard count > 0, let raw = array.pointee.raw, array.pointee.rawStride == 1 else { return .numbers([]) }
        let numbers = (0..<count).map { doubleValue(raw[$0]) }
        guard numbers.allSatisfy({ $0.isFinite && abs($0) <= maximumViewNumber }) else { return viewTreeFailure(.invalidPathNumber) }
        return .numbers(numbers)
    }

    @inline(never)
    private func beginStyleNesting() -> StyleNesting {
        let nesting = StyleNesting(
            outerCostlyPeak: costlyContainerPeak,
            outerUnavailablePeak: unavailableViewPeak,
            costlyBase: costlyContainerNesting,
            unavailableBase: unavailableViewNesting
        )
        costlyContainerPeak = costlyContainerNesting
        unavailableViewPeak = unavailableViewNesting
        return nesting
    }

    @inline(never)
    private func finishStyleReceiver(_ nesting: inout StyleNesting?) {
        guard var current = nesting else { return }
        current.receiverCostlyDepth = costlyContainerPeak - current.costlyBase
        current.receiverUnavailableDepth = unavailableViewPeak - current.unavailableBase
        costlyContainerPeak = costlyContainerNesting
        unavailableViewPeak = unavailableViewNesting
        nesting = current
    }

    @inline(never)
    private func finishStyleNesting(_ nesting: StyleNesting) -> Bool {
        let costlyPeak = costlyContainerPeak + nesting.receiverCostlyDepth
        let unavailablePeak = unavailableViewPeak + nesting.receiverUnavailableDepth
        costlyContainerPeak = max(nesting.outerCostlyPeak, costlyPeak)
        unavailableViewPeak = max(nesting.outerUnavailablePeak, unavailablePeak)
        guard costlyPeak <= maximumCostlyContainerNesting else {
            setViewTreeProblem(.containersNestedTooDeeply)
            return false
        }
        guard unavailablePeak <= maximumUnavailableViewNesting else {
            setViewTreeProblem(.unavailableViewsNestedTooDeeply)
            return false
        }
        return true
    }

    @inline(never)
    private func formRowRole(_ layout: ViewLayout, isForm: Bool) -> FormRowRole? {
        guard formRows >= 0 else { return .outside }
        if isForm { return .group }
        guard isFormRowPosition else { return .outside }
        if program.formRowGroupAPIs.contains(layout.api) { return .group }
        if layout.arguments.first == .view { return .passThrough }
        return countFormRow() ? .outside : nil
    }

    @inline(never)
    private func countFormRow() -> Bool {
        formRows += 1
        guard formRows <= maximumFormRows else {
            setViewTreeProblem(.formTooLarge)
            return false
        }
        return true
    }

    @inline(never)
    private func enterUnavailableView() -> Bool {
        guard unavailableViewNesting < maximumUnavailableViewNesting else {
            setViewTreeProblem(.unavailableViewsNestedTooDeeply)
            return false
        }
        unavailableViewNesting += 1
        unavailableViewPeak = max(unavailableViewPeak, unavailableViewNesting)
        return true
    }

    @inline(never)
    private func countGeometryReader(_ api: Int) -> Bool {
        guard api == geometryReaderViewAPI else { return true }
        geometryReaderCount += 1
        guard geometryReaderCount <= maximumGeometryReaders else {
            costlyContainerNesting -= 1
            setViewTreeProblem(.tooManyGeometryReaders)
            return false
        }
        return true
    }

    @inline(never)
    private func enterCostlyContainer() -> Bool {
        guard costlyContainerNesting < maximumCostlyContainerNesting else {
            setViewTreeProblem(.containersNestedTooDeeply)
            return false
        }
        costlyContainerNesting += 1
        costlyContainerPeak = max(costlyContainerPeak, costlyContainerNesting)
        return true
    }

    @inline(never)
    func valueNode(_ reference: Ref) -> ViewNode? {
        viewNode(reference, depth: 0, nesting: .none)
    }

    private func isRawViewArgument(_ kind: ViewArgumentKind?) -> Bool {
        kind == .double || kind == .int || kind == .bool || kind == .date
    }

    private func isRefViewArgument(_ kind: ViewArgumentKind?) -> Bool {
        kind != nil && !isRawViewArgument(kind)
    }

    private func viewArgument(_ kind: ViewArgumentKind, raw value: Int) -> ViewArgument {
        switch kind {
        case .double, .date: .double(Double(bitPattern: UInt64(bitPattern: Int64(value))))
        case .bool: .bool(value != 0)
        default: .int(value)
        }
    }

    private func isBindingViewArgument(_ kind: ViewArgumentKind) -> Bool {
        kind == .boolBinding || kind == .stringBinding || kind == .intBinding || kind == .doubleBinding || kind == .dateBinding
            || kind == .optionalIntBinding || kind == .optionalDoubleBinding
    }

    private func bindingPlace(_ position: Int) -> UInt64 {
        mixedIdentity(identityCount > 0 ? identityPath[identityCount - 1] : identitySeed, position)
    }

    @inline(never)
    private func boundArgument(_ reference: Ref, kind: ViewArgumentKind, place: UInt64) -> ViewArgument? {
        guard let reference, let target = bindingTarget(reference) else { return viewTreeFailure(.invalidViewArgument) }
        let leaf: BindingLeaf
        switch locateLeaf(target, unique: false) {
        case .found(let found): leaf = found
        case .failed(let reason): return viewTreeFailure(reason)
        }
        guard leaf.fits(raw: rawSlots(ofBinding: kind), refs: kind == .stringBinding ? 1 : 0) else {
            return viewTreeFailure(.invalidViewArgument)
        }
        let id = bindingID(target, kind: kind, place: place)
        if kind == .optionalIntBinding || kind == .optionalDoubleBinding {
            return optionalNumberArgument(leaf, kind: kind, id: id)
        }
        if kind == .stringBinding {
            guard let refs = leaf.refs, refs.pointee?.pointee.kind == .string else { return viewTreeFailure(.invalidViewArgument) }
            return .stringBinding(id, stringValue(refs.pointee))
        }
        guard let value = leaf.raw?.pointee else { return viewTreeFailure(.invalidViewArgument) }
        switch kind {
        case .boolBinding:
            return .boolBinding(id, value != 0)
        case .intBinding:
            guard Double(value).magnitude <= maximumViewNumber else { return viewTreeFailure(.invalidViewArgument) }
            return .intBinding(id, value)
        case .dateBinding:
            let seconds = Double(bitPattern: UInt64(bitPattern: Int64(value)))
            guard abs(seconds) <= maximumViewDateSeconds else { return viewTreeFailure(.invalidViewArgument) }
            return .doubleBinding(id, seconds)
        default:
            let number = Double(bitPattern: UInt64(bitPattern: Int64(value)))
            guard abs(number) <= maximumViewNumber else { return viewTreeFailure(.invalidViewArgument) }
            return .doubleBinding(id, number)
        }
    }

    private func rawSlots(ofBinding kind: ViewArgumentKind) -> Int {
        switch kind {
        case .stringBinding: 0
        case .optionalIntBinding, .optionalDoubleBinding: 2
        default: 1
        }
    }

    @inline(never)
    private func optionalNumberArgument(_ leaf: BindingLeaf, kind: ViewArgumentKind, id: Int) -> ViewArgument? {
        guard let raw = leaf.raw else { return viewTreeFailure(.invalidViewArgument) }
        let isPresent = raw[0] != 0
        if kind == .optionalIntBinding {
            guard !isPresent || Double(raw[1]).magnitude <= maximumViewNumber else { return viewTreeFailure(.invalidViewArgument) }
            return .optionalIntBinding(id, isPresent ? raw[1] : nil)
        }
        let number = Double(bitPattern: UInt64(bitPattern: Int64(raw[1])))
        guard !isPresent || abs(number) <= maximumViewNumber else { return viewTreeFailure(.invalidViewArgument) }
        return .optionalDoubleBinding(id, isPresent ? number : nil)
    }

    func setViewTreeProblem(_ reason: TrapReason) {
        treeProblem = reason
        treeProblemPosition = readingViewPosition
    }

    private func viewTreeFailure(_ reason: TrapReason) -> ViewArgument? {
        setViewTreeProblem(reason)
        return nil
    }

    private func elementStep(_ kind: ViewArgumentKind?, _ storage: UnsafeMutablePointer<StorageObject>) -> Int {
        if kind == .int { return storage.pointee.raw[0] }
        var hash: UInt64 = 0xCBF2_9CE4_8422_2325
        for byte in stringValue(storage.pointee.refs[0]).utf8 {
            hash = (hash ^ UInt64(byte)) &* 0x0000_0100_0000_01B3
        }
        return Int(bitPattern: UInt(hash))
    }

    private func viewArgument(_ kind: ViewArgumentKind, reference: Ref, depth: Int, nesting: ControlNesting, keyedRows: Bool) -> ViewArgument? {
        guard holdsObject(reference, expectedBy: kind) else { return viewTreeFailure(.invalidViewArgument) }
        switch kind {
        case .string:
            return .string(stringValue(reference))
        case .view:
            return viewNode(reference, depth: depth, nesting: nesting).map { .view($0) }
        case .action:
            return .action(actionID(reference))
        case .numbers:
            return pathNumbers(reference)
        default:
            let array = arrayPointer(reference)
            return .views((0..<array.pointee.count).compactMap { element in
                let entered = !keyedRows && enterIdentity(element)
                defer { if entered { leaveIdentity(1) } }
                return viewNode(array.pointee.refs?[element], depth: depth, nesting: nesting)
            })
        }
    }

    private func holdsObject(_ reference: Ref, expectedBy kind: ViewArgumentKind) -> Bool {
        switch kind {
        case .string: reference?.pointee.kind == .string
        case .view: reference == nil || reference?.pointee.kind == .storage
        case .action: reference == nil || reference?.pointee.kind == .storage
        default: reference?.pointee.kind == .array
        }
    }

    private func canHoldAction(_ kind: ViewArgumentKind) -> Bool {
        kind == .view || kind == .views || kind == .action
    }

    private func enterIdentity(_ step: Int) -> Bool {
        guard identityCount < maximumIdentityLevels else {
            setViewTreeProblem(.viewTreeTooLarge)
            return false
        }
        let parent = identityCount > 0 ? identityPath[identityCount - 1] : identitySeed
        (identityPath + identityCount).initialize(to: mixedIdentity(parent, step))
        identityCount += 1
        return true
    }

    private func leaveIdentity(_ count: Int) {
        identityCount -= count
    }

    private func changeCallbackIdentity() -> Int {
        defer { nextIdentity += 1 }
        noteChangeCallbackID(nextIdentity)
        return nextIdentity
    }

    private func currentIdentity() -> Int {
        let key = Int(bitPattern: UInt(identityCount > 0 ? identityPath[identityCount - 1] : identitySeed))
        guard visitedIdentities[key] == nil else {
            defer { nextIdentity += 1 }
            return nextIdentity
        }
        let identity = identities[key] ?? nextIdentity
        if identity == nextIdentity { nextIdentity += 1 }
        visitedIdentities[key] = identity
        return identity
    }

    private func removedAction(_ index: Int) -> RecordedAction? {
        intermediateAction(index) ?? removedActions.last(where: { $0.identity == index })
    }

    private func actionID(_ closure: Ref) -> Int {
        let identity = readsChangeCallback ? changeCallbackIdentity() : currentIdentity()
        retain(closure)
        pendingActions.append(RecordedAction(identity: identity, closure: closure))
        return identity
    }

    private func bindingID(_ target: BindingTarget, kind: ViewArgumentKind, place: UInt64) -> Int {
        let root = target.isConstant ? nil : target.root
        let key = BindingKey(place: place, root: root, path: Array(target.path))
        if let id = pendingBindingIDs[key] { return id }
        let id = bindingIDs[key] ?? nextBindingID
        if id == nextBindingID { nextBindingID += 1 }
        retain(root)
        pendingBindingIDs[key] = id
        pendingBindings[id] = BoundState(root: root, path: key.path, position: target.position, kind: kind)
        return id
    }

    private func ensureStack(raw: Int, ref: Int) {
        if raw > rawCapacity {
            let capacity = max(rawCapacity * 2, raw)
            let grown = UnsafeMutablePointer<Int>.allocate(capacity: capacity)
            grown.moveInitialize(from: rawStack, count: rawCapacity)
            (grown + rawCapacity).initialize(repeating: 0, count: capacity - rawCapacity)
            rawStack.deallocate()
            rawStack = grown
            rawCapacity = capacity
        }
        if ref > refCapacity {
            let capacity = max(refCapacity * 2, ref)
            let grown = UnsafeMutablePointer<Ref>.allocate(capacity: capacity)
            grown.moveInitialize(from: refStack, count: refCapacity)
            (grown + refCapacity).initialize(repeating: nil, count: capacity - refCapacity)
            refStack.deallocate()
            refStack = grown
            refCapacity = capacity
        }
        heap.chargedBytes = (rawCapacity + refCapacity) * MemoryLayout<Int>.size + outputBytes
    }

    private func growFrames() {
        let capacity = frameCapacity * 2
        let grown = UnsafeMutablePointer<CallFrame>.allocate(capacity: capacity)
        grown.moveInitialize(from: frames, count: depth + 1)
        frames.deallocate()
        frames = grown
        frameCapacity = capacity
    }

    var runningFunction: Int {
        Int(frames[depth].function)
    }

    func positionFor(function: Int, offset: Int) -> Int32 {
        let positions = program.functions[function].positions
        guard !positions.isEmpty else { return 0 }
        return positions[min(max(offset, 0), positions.count - 1)]
    }

    @inline(never)
    private func trapped(_ reason: TrapReason, offset: Int) -> MachineStatus {
        finished = true
        return .trapped(MachineTrap(reason: reason, position: positionFor(function: runningFunction, offset: offset), detail: trapDetail(for: reason)))
    }

    @inline(never)
    private func startingBudget(stepQuantum: Int) -> Int {
        min(max(stepQuantum, 1), limits.maximumSteps - stepsUsed)
    }

    @inline(always)
    private func pushFrame(callee: Int, rawBase: Int, refBase: Int, returnOffset: Int32) -> TrapReason? {
        let target = functions[callee]
        frames[depth].returnOffset = returnOffset
        if depth + 1 >= limits.maximumCallDepth {
            return .callDepthExceeded
        }
        if depth + 2 >= frameCapacity {
            growFrames()
        }
        ensureStack(raw: rawBase + target.rawSlots, ref: refBase + target.refSlots)
        if heap.isOverLimit {
            return .memoryLimitExceeded
        }
        depth += 1
        (frames + depth).initialize(to: CallFrame(function: Int32(callee), returnOffset: 0, rawBase: rawBase, refBase: refBase))
        return nil
    }

    public func run(stepQuantum: Int = .max) -> MachineStatus {
        guard !finished else { return .completed }

        let entryFrame = frames[depth]
        var codeBase = UnsafePointer(functions[Int(entryFrame.function)].code)
        var pc = codeBase + savedOffset
        var raw = rawStack + entryFrame.rawBase
        var refs = refStack + entryFrame.refBase
        var budget = startingBudget(stepQuantum: stepQuantum)
        let initialBudget = budget

        while true {
            let instruction = pc.pointee
            pc += 1
            let a = Int(instruction.a)
            let b = Int(instruction.b)
            let c = Int(instruction.c)

            switch instruction.op {
            case .loadInt:
                raw[a] = Int(instruction.wide)
            case .loadRawConstant:
                raw[a] = rawConstants[Int(instruction.wide)]
            case .moveRaw:
                raw[a] = raw[b]
            case .moveRawRange:
                (raw + a).update(from: raw + b, count: c)

            case .loadString:
                let value = stringConstants[Int(instruction.wide)]
                retain(value)
                heap.release(refs[a])
                refs[a] = value
            case .moveRef:
                let value = refs[b]
                retain(value)
                heap.release(refs[a])
                refs[a] = value
            case .takeRef:
                let value = refs[b]
                refs[b] = nil
                heap.release(refs[a])
                refs[a] = value
            case .moveRefRange:
                moveReferenceRange(refs, to: a, from: b, count: c)
            case .takeRefRange:
                takeReferenceRange(refs, to: a, from: b, count: c)
            case .clearRef:
                heap.release(refs[a])
                refs[a] = nil
            case .clearRefRange:
                clearReferenceRange(refs, from: a, count: b)

            case .addInt:
                let (value, overflow) = raw[b].addingReportingOverflow(raw[c])
                if overflow { return trapped(.arithmeticOverflow, offset: pc - codeBase - 1) }
                raw[a] = value
            case .subInt:
                let (value, overflow) = raw[b].subtractingReportingOverflow(raw[c])
                if overflow { return trapped(.arithmeticOverflow, offset: pc - codeBase - 1) }
                raw[a] = value
            case .mulInt:
                let (value, overflow) = raw[b].multipliedReportingOverflow(by: raw[c])
                if overflow { return trapped(.arithmeticOverflow, offset: pc - codeBase - 1) }
                raw[a] = value
            case .divInt:
                if raw[c] == 0 { return trapped(.divisionByZero, offset: pc - codeBase - 1) }
                let (value, overflow) = raw[b].dividedReportingOverflow(by: raw[c])
                if overflow { return trapped(.arithmeticOverflow, offset: pc - codeBase - 1) }
                raw[a] = value
            case .remInt:
                if raw[c] == 0 { return trapped(.divisionByZero, offset: pc - codeBase - 1) }
                let (value, overflow) = raw[b].remainderReportingOverflow(dividingBy: raw[c])
                if overflow { return trapped(.arithmeticOverflow, offset: pc - codeBase - 1) }
                raw[a] = value
            case .negInt:
                let (value, overflow) = 0.subtractingReportingOverflow(raw[b])
                if overflow { return trapped(.arithmeticOverflow, offset: pc - codeBase - 1) }
                raw[a] = value
            case .addIntImmediate:
                let (value, overflow) = raw[b].addingReportingOverflow(Int(Int16(bitPattern: instruction.c)))
                if overflow { return trapped(.arithmeticOverflow, offset: pc - codeBase - 1) }
                raw[a] = value
            case .eqInt:
                raw[a] = raw[b] == raw[c] ? 1 : 0
            case .neInt:
                raw[a] = raw[b] != raw[c] ? 1 : 0
            case .ltInt:
                raw[a] = raw[b] < raw[c] ? 1 : 0
            case .leInt:
                raw[a] = raw[b] <= raw[c] ? 1 : 0

            case .addDouble:
                raw[a] = bits(double(raw[b]) + double(raw[c]))
            case .subDouble:
                raw[a] = bits(double(raw[b]) - double(raw[c]))
            case .mulDouble:
                raw[a] = bits(double(raw[b]) * double(raw[c]))
            case .divDouble:
                raw[a] = bits(double(raw[b]) / double(raw[c]))
            case .negDouble:
                raw[a] = bits(-double(raw[b]))
            case .eqDouble:
                raw[a] = double(raw[b]) == double(raw[c]) ? 1 : 0
            case .neDouble:
                raw[a] = double(raw[b]) != double(raw[c]) ? 1 : 0
            case .ltDouble:
                raw[a] = double(raw[b]) < double(raw[c]) ? 1 : 0
            case .leDouble:
                raw[a] = double(raw[b]) <= double(raw[c]) ? 1 : 0
            case .minDouble:
                raw[a] = bits(min(double(raw[b]), double(raw[c])))
            case .maxDouble:
                raw[a] = bits(max(double(raw[b]), double(raw[c])))

            case .absDouble:
                raw[a] = bits(abs(double(raw[b])))
            case .minInt:
                raw[a] = min(raw[b], raw[c])
            case .maxInt:
                raw[a] = max(raw[b], raw[c])
            case .absInt:
                if raw[b] == .min { return trapped(.arithmeticOverflow, offset: pc - codeBase - 1) }
                raw[a] = abs(raw[b])

            case .intToDouble:
                raw[a] = bits(Double(raw[b]))
            case .doubleToInt:
                guard let value = Int(exactly: double(raw[b]).rounded(.towardZero)) else {
                    return trapped(.invalidNumericConversion, offset: pc - codeBase - 1)
                }
                raw[a] = value
            case .notBool:
                raw[a] = raw[b] ^ 1

            case .jump:
                let distance = Int(instruction.wide)
                if distance < 0 {
                    budget &-= 1
                    if budget <= 0 {
                        pc += distance
                        return pauseOrTrap(stepsSpent: initialBudget &- budget, offset: pc - codeBase, stepQuantum: stepQuantum)
                    }
                }
                pc += distance
            case .jumpIfTrue:
                if _slowPath(raw[a] != 0) { pc += Int(instruction.wide) }
            case .jumpIfFalse:
                if _slowPath(raw[a] == 0) { pc += Int(instruction.wide) }
            case .jumpIfGreaterEqualInt:
                if _slowPath(raw[a] >= raw[b]) { pc += Int(Int16(bitPattern: instruction.c)) }
            case .jumpIfLessInt:
                if raw[a] < raw[b] {
                    budget &-= 1
                    if budget <= 0 {
                        pc += Int(Int16(bitPattern: instruction.c))
                        return pauseOrTrap(stepsSpent: initialBudget &- budget, offset: pc - codeBase, stepQuantum: stepQuantum)
                    }
                    pc += Int(Int16(bitPattern: instruction.c))
                }
            case .chargedJumpIfLessInt:
                budget &-= 1
                let loopStart = pc + Int(Int16(bitPattern: instruction.c))
                if _fastPath(raw[a] < raw[b]) {
                    pc = loopStart
                    if budget <= 0 {
                        return pauseOrTrap(stepsSpent: initialBudget &- budget, offset: loopStart - codeBase - 1, stepQuantum: stepQuantum)
                    }
                } else if budget <= 0 {
                    return pauseOrTrap(stepsSpent: initialBudget &- budget, offset: loopStart - codeBase - 1, stepQuantum: stepQuantum)
                }

            case .call:
                budget &-= 1
                if budget < 0 {
                    pc -= 1
                    return pauseOrTrap(stepsSpent: initialBudget, offset: pc - codeBase, stepQuantum: stepQuantum)
                }
                let rawBase = frames[depth].rawBase + b
                let refBase = frames[depth].refBase + c
                if let reason = pushFrame(callee: a, rawBase: rawBase, refBase: refBase, returnOffset: Int32(pc - codeBase)) {
                    return trapped(reason, offset: pc - codeBase - 1)
                }
                codeBase = UnsafePointer(functions[a].code)
                pc = codeBase
                raw = rawStack + rawBase
                refs = refStack + refBase
            case .callClosure:
                budget &-= 1
                if budget < 0 {
                    pc -= 1
                    return pauseOrTrap(stepsSpent: initialBudget, offset: pc - codeBase, stepQuantum: stepQuantum)
                }
                let closure = storagePointer(refs[a])
                let callee = Int(closure.pointee.function)
                let rawBase = frames[depth].rawBase + b
                let refBase = frames[depth].refBase + c
                if let reason = pushFrame(callee: callee, rawBase: rawBase, refBase: refBase, returnOffset: Int32(pc - codeBase)) {
                    return trapped(reason, offset: pc - codeBase - 1)
                }
                let target = functions[callee]
                codeBase = UnsafePointer(target.code)
                pc = codeBase
                raw = rawStack + rawBase
                refs = refStack + refBase
                let rawCaptures = Int(closure.pointee.rawCount)
                let refCaptures = Int(closure.pointee.refCount)
                for index in 0..<rawCaptures {
                    raw[target.captureRawStart + index] = closure.pointee.raw[index]
                }
                for index in 0..<refCaptures {
                    let value = closure.pointee.refs[index]
                    retain(value)
                    heap.release(refs[target.captureRefStart + index])
                    refs[target.captureRefStart + index] = value
                }
                if let slot = target.selfClosureSlot {
                    let value = UnsafeMutableRawPointer(closure).assumingMemoryBound(to: ObjectHeader.self)
                    retain(value)
                    heap.release(refs[slot])
                    refs[slot] = value
                }
            case .ret:
                let refSlots = functions[Int(frames[depth].function)].refSlots
                if a < refSlots {
                    for index in a..<refSlots {
                        heap.release(refs[index])
                        refs[index] = nil
                    }
                }
                if depth == 0 {
                    finished = true
                    savedOffset = 0
                    stepsUsed += initialBudget &- budget
                    return .completed
                }
                depth -= 1
                let frame = frames[depth]
                codeBase = UnsafePointer(functions[Int(frame.function)].code)
                pc = codeBase + Int(frame.returnOffset)
                raw = rawStack + frame.rawBase
                refs = refStack + frame.refBase
            case .trap:
                return trapped(TrapReason(rawValue: instruction.a) ?? .nilUnwrap, offset: pc - codeBase - 1)

            case .makeClosure:
                if !makeClosure(into: refs + a, function: b, layout: c, raw: raw, refs: refs) {
                    return trapped(.memoryLimitExceeded, offset: pc - codeBase - 1)
                }
            case .makeView:
                let isValid = makeView(layoutIndex: Int(pc.pointee.a), target: refs + a, raw: raw + b, refs: refs + c)
                pc += 1
                if !isValid { return trapped(.invalidViewArgument, offset: pc - codeBase - 2) }
                if heap.isOverLimit { return trapped(.memoryLimitExceeded, offset: pc - codeBase - 1) }
            case .newBox:
                let box = heap.makeStorage(function: -1, rawCount: b, refCount: c)
                heap.release(refs[a])
                refs[a] = box
                if heap.isOverLimit { return trapped(.memoryLimitExceeded, offset: pc - codeBase - 1) }
            case .boxLoadRaw:
                let storage = storagePointer(refs[b])
                if storage.pointee.modifiedSlots & rawSlotAccessBit(c) != 0 {
                    return trapped(.overlappingAccess, offset: pc - codeBase - 1)
                }
                raw[a] = storage.pointee.raw[c]
            case .boxStoreRaw:
                let storage = storagePointer(refs[a])
                if storage.pointee.modifiedSlots & rawSlotAccessBit(c) != 0 {
                    return trapped(.overlappingAccess, offset: pc - codeBase - 1)
                }
                storage.pointee.raw[c] = raw[b]
            case .boxLoadRef:
                let storage = storagePointer(refs[b])
                if storage.pointee.modifiedSlots & refSlotAccessBit(c) != 0 {
                    return trapped(.overlappingAccess, offset: pc - codeBase - 1)
                }
                let value = storage.pointee.refs[c]
                retain(value)
                heap.release(refs[a])
                refs[a] = value
            case .boxTakeRef:
                let storage = storagePointer(refs[b])
                if storage.pointee.modifiedSlots & refSlotAccessBit(c) != 0 {
                    return trapped(.overlappingAccess, offset: pc - codeBase - 1)
                }
                let value = storage.pointee.refs[c]
                storage.pointee.refs[c] = nil
                heap.release(refs[a])
                refs[a] = value
            case .boxStoreRef:
                let storage = storagePointer(refs[a])
                if storage.pointee.modifiedSlots & refSlotAccessBit(c) != 0 {
                    return trapped(.overlappingAccess, offset: pc - codeBase - 1)
                }
                let value = refs[b]
                retain(value)
                heap.release(storage.pointee.refs[c])
                storage.pointee.refs[c] = value
            case .boxBeginAccess:
                let storage = storagePointer(refs[a])
                let slots = UInt32(instruction.b) | UInt32(instruction.c) << 16
                if storage.pointee.modifiedSlots & slots != 0 {
                    return trapped(.overlappingAccess, offset: pc - codeBase - 1)
                }
                storage.pointee.modifiedSlots |= slots
            case .boxEndAccess:
                storagePointer(refs[a]).pointee.modifiedSlots &= ~(UInt32(instruction.b) | UInt32(instruction.c) << 16)

            case .globalLoadRaw:
                raw[a] = globalRaw[Int(instruction.wide)]
            case .globalStoreRaw:
                globalRaw[Int(instruction.wide)] = raw[a]
            case .globalLoadRef:
                let value = globalRefs[Int(instruction.wide)]
                guard value != nil else {
                    return trapped(.uninitializedGlobal, offset: pc - codeBase - 1)
                }
                retain(value)
                heap.release(refs[a])
                refs[a] = value
            case .globalLoadNilableRef:
                let value = globalRefs[Int(instruction.wide)]
                retain(value)
                heap.release(refs[a])
                refs[a] = value
            case .viewEnter:
                if !enterView(site: Int(instruction.wide)) {
                    return trapped(.viewTreeTooLarge, offset: pc - codeBase - 1)
                }
            case .viewEnterKey:
                if !enterElement(isText: b != 0, register: a, raw: raw, refs: refs) {
                    return trapped(.viewTreeTooLarge, offset: pc - codeBase - 1)
                }
            case .viewExit:
                exitView()
            case .viewStateLoad:
                raw[b] = loadViewState(index: c, target: refs + a) ? 1 : 0
            case .viewStateStore:
                storeViewState(index: c, refs[a])
            case .globalMarkInitialized:
                globalInitialized[Int(instruction.wide)] = true
            case .globalRequireInitialized:
                if !globalInitialized[Int(instruction.wide)] {
                    return trapped(.uninitializedGlobal, offset: pc - codeBase - 1)
                }
            case .globalStoreRef:
                let value = refs[a]
                retain(value)
                let index = Int(instruction.wide)
                heap.release(globalRefs[index])
                globalRefs[index] = value

            case .globalTakeRef:
                let index = Int(instruction.wide)
                let value = globalRefs[index]
                globalRefs[index] = nil
                heap.release(refs[a])
                refs[a] = value
            case .globalCheckAccess:
                if globalAccess[Int(instruction.wide)] {
                    return trapped(.overlappingAccess, offset: pc - codeBase - 1)
                }
            case .globalBeginAccess:
                let index = Int(instruction.wide)
                if globalAccess[index] {
                    return trapped(.overlappingAccess, offset: pc - codeBase - 1)
                }
                globalAccess[index] = true
            case .globalEndAccess:
                globalAccess[Int(instruction.wide)] = false

            case .newArray:
                let array = heap.makeArray(rawStride: b, refStride: c)
                heap.release(refs[a])
                refs[a] = array
            case .arrayCount:
                raw[a] = arrayPointer(refs[b]).pointee.count
            case .arrayAppend:
                if ensureUnique(refs + a, additional: 1) {
                    budget = takeSliceCharge(from: budget)
                }
                let array = arrayPointer(refs[a])
                let count = array.pointee.count
                if count == array.pointee.capacity {
                    heap.reserve(array, capacity: max(count * 2, 4))
                    if heap.isOverLimit { return trapped(.memoryLimitExceeded, offset: pc - codeBase - 1) }
                }
                let rawStride = Int(array.pointee.rawStride)
                let refStride = Int(array.pointee.refStride)
                if rawStride > 0, let target = array.pointee.raw {
                    (target + count * rawStride).initialize(from: raw + b, count: rawStride)
                }
                if refStride > 0, let target = array.pointee.refs {
                    for offset in 0..<refStride {
                        (target + count * refStride + offset).initialize(to: refs[c + offset])
                        refs[c + offset] = nil
                    }
                }
                array.pointee.count = count + 1
            case .arrayGetRaw:
                let array = arrayPointer(refs[b])
                let index = raw[c]
                guard index >= 0, index < array.pointee.count else {
                    return trapped(.indexOutOfRange, offset: pc - codeBase - 1)
                }
                raw[a] = array.pointee.raw.unsafelyUnwrapped[index]
            case .arrayGetRef:
                let array = arrayPointer(refs[b])
                let index = raw[c]
                guard index >= 0, index < array.pointee.count else {
                    return trapped(.indexOutOfRange, offset: pc - codeBase - 1)
                }
                let value = array.pointee.refs.unsafelyUnwrapped[index]
                retain(value)
                heap.release(refs[a])
                refs[a] = value
            case .arraySetRaw:
                let index = raw[b]
                guard index >= 0, index < arrayPointer(refs[a]).pointee.count else {
                    return trapped(.indexOutOfRange, offset: pc - codeBase - 1)
                }
                if ensureUnique(refs + a, additional: 0) {
                    budget = takeSliceCharge(from: budget)
                }
                arrayPointer(refs[a]).pointee.raw.unsafelyUnwrapped[index] = raw[c]
            case .arraySetRef:
                let index = raw[b]
                guard index >= 0, index < arrayPointer(refs[a]).pointee.count else {
                    return trapped(.indexOutOfRange, offset: pc - codeBase - 1)
                }
                if ensureUnique(refs + a, additional: 0) {
                    budget = takeSliceCharge(from: budget)
                }
                let elements = arrayPointer(refs[a]).pointee.refs.unsafelyUnwrapped
                let value = refs[c]
                refs[c] = nil
                heap.release(elements[index])
                elements[index] = value
            case .arrayGet, .arrayTake:
                let extended = pc.pointee
                pc += 1
                let isTake = instruction.op == .arrayTake
                let index = raw[c]
                guard index >= 0, index < arrayPointer(refs[b]).pointee.count else {
                    return trapped(.indexOutOfRange, offset: pc - codeBase - 2)
                }
                if isTake {
                    if ensureUnique(refs + b, additional: 0) {
                        budget = takeSliceCharge(from: budget)
                    }
                }
                let array = arrayPointer(refs[b])
                let rawStride = Int(array.pointee.rawStride)
                let refStride = Int(array.pointee.refStride)
                if rawStride > 0, let source = array.pointee.raw {
                    (raw + a).update(from: source + index * rawStride, count: rawStride)
                }
                if refStride > 0, let source = array.pointee.refs {
                    let refTarget = Int(extended.a)
                    for offset in 0..<refStride {
                        let slot = source + index * refStride + offset
                        let value = slot.pointee
                        if isTake {
                            slot.pointee = nil
                        } else {
                            retain(value)
                        }
                        heap.release(refs[refTarget + offset])
                        refs[refTarget + offset] = value
                    }
                }
            case .arraySet:
                let extended = pc.pointee
                pc += 1
                let index = raw[b]
                guard index >= 0, index < arrayPointer(refs[a]).pointee.count else {
                    return trapped(.indexOutOfRange, offset: pc - codeBase - 2)
                }
                if ensureUnique(refs + a, additional: 0) {
                    budget = takeSliceCharge(from: budget)
                }
                let array = arrayPointer(refs[a])
                let rawStride = Int(array.pointee.rawStride)
                let refStride = Int(array.pointee.refStride)
                if rawStride > 0, let target = array.pointee.raw {
                    (target + index * rawStride).update(from: raw + c, count: rawStride)
                }
                if refStride > 0, let target = array.pointee.refs {
                    let refSource = Int(extended.a)
                    for offset in 0..<refStride {
                        let slot = target + index * refStride + offset
                        let value = refs[refSource + offset]
                        refs[refSource + offset] = nil
                        heap.release(slot.pointee)
                        slot.pointee = value
                    }
                }
            case .arrayInsert:
                if let trap = insertIntoArray(refs + a, raw: raw + b, refs: refs + c) {
                    return trapped(trap, offset: pc - codeBase - 1)
                }
                if sliceCharge != 0 {
                    budget = takeSliceCharge(from: budget)
                }
            case .arrayRemoveAt:
                if let trap = removeFromArray(refs + a, raw: raw + b, refs: refs + c) {
                    return trapped(trap, offset: pc - codeBase - 1)
                }
                if sliceCharge != 0 {
                    budget = takeSliceCharge(from: budget)
                }
            case .arrayRemoveLast:
                if arrayPointer(refs[a]).pointee.count == 0 {
                    return trapped(.emptyCollection, offset: pc - codeBase - 1)
                }
                if ensureUnique(refs + a, additional: 0) {
                    budget = takeSliceCharge(from: budget)
                }
                let array = arrayPointer(refs[a])
                let last = array.pointee.count - 1
                let rawStride = Int(array.pointee.rawStride)
                let refStride = Int(array.pointee.refStride)
                if rawStride > 0, let source = array.pointee.raw {
                    (raw + b).update(from: source + last * rawStride, count: rawStride)
                }
                if refStride > 0, let source = array.pointee.refs {
                    for offset in 0..<refStride {
                        heap.release(refs[c + offset])
                        refs[c + offset] = source[last * refStride + offset]
                    }
                }
                array.pointee.count = last
            case .arrayContainsRaw:
                let array = arrayPointer(refs[b])
                var found = 0
                if let elements = array.pointee.raw {
                    let needle = raw[c]
                    for index in 0..<array.pointee.count where elements[index] == needle {
                        found = 1
                        break
                    }
                }
                raw[a] = found
            case .arrayContainsDouble:
                let array = arrayPointer(refs[b])
                var found = 0
                if let elements = array.pointee.raw {
                    let needle = double(raw[c])
                    for index in 0..<array.pointee.count where double(elements[index]) == needle {
                        found = 1
                        break
                    }
                }
                raw[a] = found
            case .arrayContainsString:
                raw[a] = arrayContainsString(refs[b], refs[c])
            case .extended:
                break

            case .concat:
                if !concatenate(into: refs + a, refs + b, count: c) {
                    return trapped(.memoryLimitExceeded, offset: pc - codeBase - 1)
                }
            case .stringEqual:
                raw[a] = stringsEqual(refs[b], refs[c])
            case .stringLess:
                raw[a] = stringIsLess(refs[b], refs[c])
            case .stringCount:
                raw[a] = characterCount(of: refs[b])
            case .stringIsEmpty:
                raw[a] = stringIsEmpty(refs[b])
            case .stringUppercased:
                storeUppercased(refs[b], into: refs + a)
            case .stringLowercased:
                storeLowercased(refs[b], into: refs + a)
            case .stringHasPrefix:
                raw[a] = string(refs[b], hasPrefix: refs[c])
            case .stringHasSuffix:
                raw[a] = string(refs[b], hasSuffix: refs[c])
            case .describe:
                let extended = pc.pointee
                pc += 1
                describe(Int(extended.a), into: refs + a, raw: raw + b, refs: refs + c)
            case .binding:
                let extended = pc.pointee
                pc += 1
                if let reason = performBinding(instruction, extended, raw: raw, refs: refs, offset: pc - codeBase - 2) {
                    return trapped(reason, offset: pc - codeBase - 2)
                }
                if sliceCharge != 0 {
                    budget = takeSliceCharge(from: budget)
                }
            case .uuid:
                let extended = pc.pointee
                pc += 1
                performUUID(instruction, extended, raw: raw, refs: refs)
            case .library:
                let extended = pc.pointee
                pc += 1
                if let reason = performLibrary(instruction, extended, raw: raw, refs: refs) {
                    return trapped(reason, offset: pc - codeBase - 2)
                }
                if sliceCharge != 0 {
                    budget = takeSliceCharge(from: budget)
                }
            case .noteWrite:
                if b != 0 {
                    noteOpenObservableAccess(refs[a])
                }
                if writeNotesAreArmed, let reason = noteArmedWrite(refs[a]) {
                    return trapped(reason, offset: pc - codeBase - 1)
                }
            case .boxLoadRawNotingWrite:
                if writeNotesAreArmed, let reason = noteArmedWrite(refs[b]) {
                    return trapped(reason, offset: pc - codeBase - 1)
                }
                let storage = storagePointer(refs[b])
                if storage.pointee.modifiedSlots & rawSlotAccessBit(c) != 0 {
                    return trapped(.overlappingAccess, offset: pc - codeBase - 1)
                }
                raw[a] = storage.pointee.raw[c]
            case .boxTakeRefNotingWrite:
                if writeNotesAreArmed, let reason = noteArmedWrite(refs[b]) {
                    return trapped(reason, offset: pc - codeBase - 1)
                }
                let storage = storagePointer(refs[b])
                if storage.pointee.modifiedSlots & refSlotAccessBit(c) != 0 {
                    return trapped(.overlappingAccess, offset: pc - codeBase - 1)
                }
                let value = storage.pointee.refs[c]
                storage.pointee.refs[c] = nil
                heap.release(refs[a])
                refs[a] = value
            case .suspend:
                stepsUsed += initialBudget &- budget
                savedOffset = pc - codeBase
                return suspend(nanoseconds: raw[b], resultRegister: frames[depth].rawBase + a)
            case .emit:
                if !emitLine(refs[a]) { return trapped(.memoryLimitExceeded, offset: pc - codeBase - 1) }
            }
        }
    }

    @inline(never)
    private func emitLine(_ reference: Ref) -> Bool {
        let line = stringValue(reference)
        output += line
        output += "\n"
        outputBytes += line.utf8.count + 1
        heap.chargedBytes = (rawCapacity + refCapacity) * MemoryLayout<Int>.size + outputBytes
        return !heap.isOverLimit
    }

    @inline(never)
    private func suspend(nanoseconds: Int, resultRegister: Int) -> MachineStatus {
        suspension = Suspension(nanoseconds: nanoseconds, resultRegister: resultRegister)
        return .suspended
    }

    @inline(never)
    func saveStack() -> SavedStack {
        let top = frames[depth]
        let topFunction = functions[Int(top.function)]
        let rawExtent = top.rawBase + topFunction.rawSlots
        let refExtent = top.refBase + topFunction.refSlots
        let frameCount = depth + 1
        let storage = heap.makeStorage(function: savedStackFunction, rawCount: frameCount * savedFrameWords + rawExtent, refCount: refExtent)
        let saved = storagePointer(storage)
        for index in 0..<frameCount {
            let frame = frames[index]
            let base = index * savedFrameWords
            saved.pointee.raw[base] = Int(frame.function)
            saved.pointee.raw[base + 1] = Int(frame.returnOffset)
            saved.pointee.raw[base + 2] = frame.rawBase
            saved.pointee.raw[base + 3] = frame.refBase
        }
        (saved.pointee.raw + frameCount * savedFrameWords).update(from: rawStack, count: rawExtent)
        for index in 0..<refExtent {
            saved.pointee.refs[index] = refStack[index]
            refStack[index] = nil
        }
        finished = true
        return SavedStack(storage: storage, frameCount: frameCount, rawExtent: rawExtent, refExtent: refExtent, offset: savedOffset)
    }

    @inline(never)
    func restoreStack(_ stack: SavedStack) {
        let saved = storagePointer(stack.storage)
        ensureStack(raw: stack.rawExtent, ref: stack.refExtent)
        while stack.frameCount + 1 >= frameCapacity {
            depth = 0
            growFrames()
        }
        for index in 0..<stack.frameCount {
            let base = index * savedFrameWords
            frames[index] = CallFrame(
                function: Int32(saved.pointee.raw[base]),
                returnOffset: Int32(saved.pointee.raw[base + 1]),
                rawBase: saved.pointee.raw[base + 2],
                refBase: saved.pointee.raw[base + 3]
            )
        }
        rawStack.update(from: saved.pointee.raw + stack.frameCount * savedFrameWords, count: stack.rawExtent)
        for index in 0..<stack.refExtent {
            heap.release(refStack[index])
            refStack[index] = saved.pointee.refs[index]
            saved.pointee.refs[index] = nil
        }
        heap.release(stack.storage)
        depth = stack.frameCount - 1
        savedOffset = stack.offset
        finished = false
        currentViewPath = 0
        viewPathStack = []
        isBuildingRootView = false
    }

    func recordedClosure(_ index: Int, isShape: Bool) -> Ref? {
        let recorded = actions.first(where: { $0.identity == index }) ?? removedAction(index)
        guard recorded?.isShape == isShape else { return nil }
        return recorded?.closure
    }

    func markShapeClosure(_ identity: Int) {
        guard let index = pendingActions.lastIndex(where: { $0.identity == identity }) else { return }
        pendingActions[index].isShape = true
    }

    func releaseStackReferences() {
        for index in 0..<refCapacity {
            heap.release(refStack[index])
            refStack[index] = nil
        }
    }

    func takeFirstReference() -> Ref {
        let value = refStack[0]
        refStack[0] = nil
        return value
    }

    func replaceFirstReference(with value: Ref) {
        heap.release(refStack[0])
        refStack[0] = value
    }

    func writeRaw(_ value: Int, at register: Int) {
        rawStack[register] = value
    }

    private func pauseOrTrap(stepsSpent: Int, offset: Int, stepQuantum: Int) -> MachineStatus {
        stepsUsed += stepsSpent
        if stepsUsed >= limits.maximumSteps {
            return trapped(.stepLimitExceeded, offset: offset)
        }
        savedOffset = offset
        return .paused
    }

    @inline(never)
    private func insertIntoArray(_ slot: UnsafeMutablePointer<Ref>, raw: UnsafeMutablePointer<Int>, refs: UnsafeMutablePointer<Ref>) -> TrapReason? {
        let index = raw.pointee
        let count = arrayPointer(slot.pointee).pointee.count
        guard index >= 0, index <= count else { return .indexOutOfRange }
        _ = ensureUnique(slot, additional: 1)
        let array = arrayPointer(slot.pointee)
        if count == array.pointee.capacity {
            heap.reserve(array, capacity: max(count * 2, 4))
            if heap.isOverLimit { return .memoryLimitExceeded }
        }
        let rawStride = Int(array.pointee.rawStride)
        let refStride = Int(array.pointee.refStride)
        if rawStride > 0, let storage = array.pointee.raw {
            let start = storage + index * rawStride
            (start + rawStride).moveInitialize(from: start, count: (count - index) * rawStride)
            start.initialize(from: raw + 1, count: rawStride)
        }
        if refStride > 0, let storage = array.pointee.refs {
            let start = storage + index * refStride
            (start + refStride).moveInitialize(from: start, count: (count - index) * refStride)
            for offset in 0..<refStride {
                (start + offset).initialize(to: refs[offset])
                refs[offset] = nil
            }
        }
        array.pointee.count = count + 1
        return nil
    }

    @inline(never)
    private func removeFromArray(_ slot: UnsafeMutablePointer<Ref>, raw: UnsafeMutablePointer<Int>, refs: UnsafeMutablePointer<Ref>) -> TrapReason? {
        let index = raw.pointee
        let count = arrayPointer(slot.pointee).pointee.count
        guard index >= 0, index < count else { return .indexOutOfRange }
        _ = ensureUnique(slot, additional: 0)
        let array = arrayPointer(slot.pointee)
        let rawStride = Int(array.pointee.rawStride)
        let refStride = Int(array.pointee.refStride)
        let following = count - index - 1
        if rawStride > 0, let storage = array.pointee.raw {
            let start = storage + index * rawStride
            raw.update(from: start, count: rawStride)
            start.moveInitialize(from: start + rawStride, count: following * rawStride)
        }
        if refStride > 0, let storage = array.pointee.refs {
            let start = storage + index * refStride
            for offset in 0..<refStride {
                heap.release(refs[offset])
                refs[offset] = start[offset]
            }
            start.moveInitialize(from: start + refStride, count: following * refStride)
        }
        array.pointee.count = count - 1
        return nil
    }

    @inline(__always)
    private func ensureUnique(_ slot: UnsafeMutablePointer<Ref>, additional: Int) -> Bool {
        guard slot.pointee.unsafelyUnwrapped.pointee.referenceCount > 1 else { return false }
        copyForWriting(slot, additional: additional)
        return true
    }

    @inline(never)
    private func copyForWriting(_ slot: UnsafeMutablePointer<Ref>, additional: Int) {
        let source = arrayPointer(slot.pointee)
        chargeCopy(of: source)
        let copy = heap.copyArray(source, extraCapacity: additional)
        heap.release(slot.pointee)
        slot.pointee = copy
    }
}

@inline(__always)
private func double(_ slot: Int) -> Double {
    Double(bitPattern: UInt64(bitPattern: Int64(slot)))
}

@inline(__always)
private func bits(_ value: Double) -> Int {
    Int(Int64(bitPattern: value.bitPattern))
}

func appendDescription(
    of descriptor: ValueDescriptor,
    raw: UnsafePointer<Int>,
    refs: UnsafePointer<Ref>,
    debug: Bool,
    to text: inout String
) {
    switch descriptor {
    case .int:
        text += String(raw.pointee)
    case .double:
        text += double(raw.pointee).description
    case .bool:
        text += raw.pointee != 0 ? "true" : "false"
    case .string:
        text += debug ? stringValue(refs.pointee).debugDescription : stringValue(refs.pointee)
    case .uuid:
        text += uuidString(high: raw.pointee, low: raw[1])
    case .date:
        text += dateDescription(double(raw.pointee))
    case .optional(let wrapped):
        if raw.pointee == 0 {
            text += "nil"
        } else {
            text += "Optional("
            appendDescription(of: wrapped, raw: raw + 1, refs: refs, debug: true, to: &text)
            text += ")"
        }
    case .array(let element):
        let array = arrayPointer(refs.pointee)
        let rawStride = Int(array.pointee.rawStride)
        let refStride = Int(array.pointee.refStride)
        let emptyRaw = 0
        let emptyRef: Ref = nil
        text += "["
        for index in 0..<array.pointee.count {
            if index > 0 { text += ", " }
            withUnsafePointer(to: emptyRaw) { rawFallback in
                withUnsafePointer(to: emptyRef) { refFallback in
                    let elementRaw = array.pointee.raw.map { UnsafePointer($0 + index * rawStride) } ?? rawFallback
                    let elementRefs = array.pointee.refs.map { UnsafePointer($0 + index * refStride) } ?? refFallback
                    appendDescription(of: element, raw: elementRaw, refs: elementRefs, debug: true, to: &text)
                }
            }
        }
        text += "]"
    case .structure(let name, let fields, _):
        appendStructure(name, fields, raw: raw, refs: refs, to: &text)
    case .enumeration(let cases, _):
        appendEnumeration(cases, raw: raw, refs: refs, to: &text)
    case .anyOf(let cases, _):
        appendAnyOf(cases, raw: raw, refs: refs, to: &text)
    }
}

private func mixedIdentity(_ parent: UInt64, _ step: Int) -> UInt64 {
    var value = parent ^ UInt64(bitPattern: Int64(step)) &* 0x9E37_79B9_7F4A_7C15
    value = (value ^ (value >> 30)) &* 0xBF58_476D_1CE4_E5B9
    value = (value ^ (value >> 27)) &* 0x94D0_49BB_1331_11EB
    return value ^ (value >> 31)
}

struct RecordedAction {
    let identity: Int
    let closure: Ref
    var isShape = false
}

private let maximumIdentityLevels = maximumViewDepth * 4 + 4
private let lazyRowsArgument = 7
private let identitySeed: UInt64 = 0x2545_F491_4F6C_DD1D

enum ElementKey: Hashable {
    case number(Int)
    case text(String)
}

struct ElementPathKey: Hashable {
    let parent: Int
    let element: ElementKey
    let generation: Int
}
