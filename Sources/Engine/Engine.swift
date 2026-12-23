import EngineBytecode
import EngineDiagnostics
import EngineCompile
import Foundation
import EngineParse
import EngineResolve
import EngineVM

@_exported import struct EngineDiagnostics.Diagnostic
@_exported import enum EngineDiagnostics.DiagnosticCode
@_exported import struct EngineDiagnostics.SourceFile
@_exported import struct EngineDiagnostics.SourceMap
@_exported import struct EngineResolve.SystemVersion
@_exported import enum EngineResolve.TargetPlatform
@_exported import struct EngineVM.ResourceLimits
@_exported import struct EngineVM.ViewNode
@_exported import enum EngineVM.ViewArgument
@_exported import enum EngineVM.ProgramChrome
@_exported import struct EngineBytecode.PackageResourceSet
@_exported import struct EngineBytecode.ModuleResources
@_exported import enum EngineVM.ProgramEvent
@_exported import struct EngineVM.GesturePayload
@_exported import struct EngineVM.CanvasDrawing
@_exported import struct EngineVM.ProgramFailure
@_exported import enum EngineBytecode.TrapReason

public struct RuntimeTrap: Sendable, Equatable {
    public let reason: String
    public let file: String?
    public let line: Int
    public let column: Int
    public let cause: TrapReason?

    init(reason: String, file: String? = nil, line: Int, column: Int = 0, cause: TrapReason? = nil) {
        self.reason = reason
        self.file = file
        self.line = line
        self.column = column
        self.cause = cause
    }

    init(_ cause: TrapReason, at position: SourcePosition, detail: String? = nil) {
        self.init(reason: detail ?? cause.message, file: position.file, line: position.line, column: position.column, cause: cause)
    }

    public var failure: ProgramFailure? {
        cause.map { ProgramFailure(reason: $0, file: file, line: line, column: column, message: reason) }
    }
}

public enum RunOutcome: Sendable {
    case completed
    case trapped(RuntimeTrap)
    case rejected([Diagnostic])
}

public struct RunResult: Sendable {
    public let output: String
    public let outcome: RunOutcome
    public var networkRefusals: [NetworkRefusal] = []
    public var refusedRequestCount = 0
    public var capabilityRefusals: [CapabilityRefusal] = []
    public var refusedCapabilityCount = 0
}

public struct CompiledProgram: Sendable {
    let program: Program
    let map: SourceMap
    var literalURLs: [LiteralURL] = []
    var capabilityNames: [LiteralCapabilityName] = []
    public internal(set) var packageResources: PackageResourceSet = .none

    public func networkWarnings(for policy: NetworkPolicy) -> [NetworkWarning] {
        literalURLs.compactMap { literal in
            guard let reason = policy.refusal(for: literal.text) else { return nil }
            let position = map.position(atUTF8Offset: literal.offset)
            return NetworkWarning(url: literal.text, host: policy.host(of: literal.text), file: position.file, line: position.line, column: position.column, reason: reason)
        }
    }

    public var hasRootView: Bool {
        program.rootView != nil
    }

    public var usesTasks: Bool {
        program.taskInvoker != nil
    }

    public var usesGeometryReaders: Bool {
        program.viewLayouts.contains { $0.api == geometryReaderViewAPI }
    }
}

public enum CompileResult: Sendable {
    case compiled(CompiledProgram)
    case rejected([Diagnostic])
}

private let compilationStackBytes = 1 << 28

public struct CompileTimings: Sendable {
    public let parse: Duration
    public let resolve: Duration
    public let emit: Duration
    public let cpuTime: Duration
}

private enum CompilationInput: Sendable {
    case single(String)
    case multiple([SourceFile], PackageResourceSet)
}

private final class CompilationJob: @unchecked Sendable {
    let work: () -> Void
    let finished = DispatchSemaphore(value: 0)

    init(work: @escaping () -> Void) {
        self.work = work
    }
}

private final class CompilationPool: @unchecked Sendable {
    static let shared = CompilationPool()

    private let lock = NSLock()
    private let pending = DispatchSemaphore(value: 0)
    private let maximumWorkers = max(1, ProcessInfo.processInfo.activeProcessorCount)
    private var queue: [CompilationJob] = []
    private var workerThreads: Set<ObjectIdentifier> = []
    private var workerCount = 0
    private var busyWorkers = 0

    func run(_ work: @escaping () -> Void) {
        let current = ObjectIdentifier(Thread.current)
        let job = CompilationJob(work: work)
        var shouldSpawn = false
        lock.lock()
        if workerThreads.contains(current) {
            lock.unlock()
            return work()
        }
        queue.append(job)
        if busyWorkers + queue.count > workerCount, workerCount < maximumWorkers {
            workerCount += 1
            shouldSpawn = true
        }
        lock.unlock()
        pending.signal()
        if shouldSpawn {
            spawnWorker()
        }
        job.finished.wait()
    }

    private func spawnWorker() {
        let thread = Thread { [unowned self] in
            self.lock.lock()
            self.workerThreads.insert(ObjectIdentifier(Thread.current))
            self.lock.unlock()
            self.processJobs()
        }
        thread.name = "PaperPlane.CompilationWorker"
        thread.stackSize = compilationStackBytes
        thread.qualityOfService = .userInitiated
        thread.start()
    }

    private func processJobs() -> Never {
        while true {
            pending.wait()
            lock.lock()
            let job = queue.removeFirst()
            busyWorkers += 1
            lock.unlock()
            autoreleasepool { job.work() }
            lock.lock()
            busyWorkers -= 1
            lock.unlock()
            job.finished.signal()
        }
    }
}

func onCompilationStack<Value>(_ work: @escaping () -> Value) -> Value? {
    var value: Value?
    CompilationPool.shared.run { value = work() }
    return value
}

private func compileOnPool(_ input: CompilationInput, system: SystemVersion, platform: TargetPlatform) -> (CompileResult, CompileTimings) {
    onCompilationStack { compileOnCurrentThread(input: input, system: system, platform: platform) }
        ?? (.rejected([]), CompileTimings(parse: .zero, resolve: .zero, emit: .zero, cpuTime: .zero))
}

public func compileProgram(source: String, system: SystemVersion? = nil, platform: TargetPlatform = .current, manifest: HostManifest? = nil) -> CompileResult {
    compileProgramTimed(source: source, system: system, platform: platform, manifest: manifest).result
}

public func compileProgram(files: [SourceFile], resources: PackageResourceSet = .none, system: SystemVersion? = nil, platform: TargetPlatform = .current, manifest: HostManifest? = nil) -> CompileResult {
    compileProgramTimed(files: files, resources: resources, system: system, platform: platform, manifest: manifest).result
}

public func compileProgramTimed(source: String, system: SystemVersion? = nil, platform: TargetPlatform = .current, manifest: HostManifest? = nil) -> (result: CompileResult, timings: CompileTimings) {
    let target = targetVersion(system, platform: platform)
    return enforcing(manifest, on: compileOnPool(.single(source), system: target, platform: platform))
}

public func compileProgramTimed(files: [SourceFile], resources: PackageResourceSet = .none, system: SystemVersion? = nil, platform: TargetPlatform = .current, manifest: HostManifest? = nil) -> (result: CompileResult, timings: CompileTimings) {
    let target = targetVersion(system, platform: platform)
    return enforcing(manifest, on: compileOnPool(.multiple(files, resources), system: target, platform: platform))
}

private func enforcing(_ manifest: HostManifest?, on compilation: (result: CompileResult, timings: CompileTimings)) -> (result: CompileResult, timings: CompileTimings) {
    guard let manifest, case .compiled(let program) = compilation.result else { return compilation }
    let diagnostics = manifest.diagnostics(for: program.capabilityNames, map: program.map)
    return diagnostics.isEmpty ? compilation : (.rejected(diagnostics), compilation.timings)
}

private func targetVersion(_ requested: SystemVersion?, platform: TargetPlatform) -> SystemVersion {
    guard platform == .current else { return requested ?? .newestInBindings(on: platform) }
    return min(requested ?? .current, .current)
}

private func cpuTimeOfTheCurrentThread() -> Duration {
    .nanoseconds(Int64(clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID)))
}

private struct StageTimings {
    let parse: Duration
    let resolve: Duration
    let emit: Duration
}

private func compileOnCurrentThread(input: CompilationInput, system: SystemVersion, platform: TargetPlatform) -> (CompileResult, CompileTimings) {
    let cpuTimeAtStart = cpuTimeOfTheCurrentThread()
    let (result, stages) = compileStages(input: input, system: system, platform: platform)
    let cpuTimeWithWorkingStateFreed = cpuTimeOfTheCurrentThread() - cpuTimeAtStart
    return (result, CompileTimings(parse: stages.parse, resolve: stages.resolve, emit: stages.emit, cpuTime: cpuTimeWithWorkingStateFreed))
}

private func compileStages(input: CompilationInput, system: SystemVersion, platform: TargetPlatform) -> (CompileResult, StageTimings) {
    let start = ContinuousClock.now
    let parsed: ParsedSource
    var resources = PackageResourceSet.none
    switch input {
    case .single(let source):
        parsed = parse(source: source)
    case .multiple(let files, let packageResources):
        if let repeated = packageResources.moduleNames.firstRepeated {
            let diagnostic = Diagnostic(code: .ambiguous, position: .unknown, item: "resources of module \(repeated) given twice", alternative: "give each package's modules their own names")
            return (.rejected([diagnostic]), StageTimings(parse: .zero, resolve: .zero, emit: .zero))
        }
        parsed = parse(files: files)
        resources = packageResources
    }
    let parsedAt = ContinuousClock.now
    guard parsed.diagnostics.isEmpty else {
        return (.rejected(parsed.diagnostics), StageTimings(parse: parsedAt - start, resolve: .zero, emit: .zero))
    }
    let resolution = resolve(parsed, system: system, platform: platform, resourceModules: resources.moduleNames)
    let resolvedAt = ContinuousClock.now
    guard let resolved = resolution.program else {
        return (.rejected(resolution.diagnostics), StageTimings(parse: parsedAt - start, resolve: resolvedAt - parsedAt, emit: .zero))
    }
    let compilation = compile(resolved, map: parsed.map)
    let measured = StageTimings(parse: parsedAt - start, resolve: resolvedAt - parsedAt, emit: ContinuousClock.now - resolvedAt)
    guard let program = compilation.program else { return (.rejected(compilation.diagnostics), measured) }
    return (.compiled(CompiledProgram(program: program, map: parsed.map, literalURLs: resolution.literalURLs, capabilityNames: resolution.capabilityNames, packageResources: resources)), measured)
}

public func runProgram(
    source: String,
    limits: ResourceLimits = ResourceLimits(),
    stepQuantum: Int = .max,
    network: NetworkAccess = .none,
    capabilities: CapabilityAccess = .none
) -> RunResult {
    switch compileProgram(source: source) {
    case .rejected(let diagnostics):
        return RunResult(output: "", outcome: .rejected(diagnostics))
    case .compiled(let compiled):
        return execute(compiled, limits: limits, stepQuantum: stepQuantum, network: network, capabilities: capabilities)
    }
}

public func runProgram(
    files: [SourceFile],
    resources: PackageResourceSet = .none,
    limits: ResourceLimits = ResourceLimits(),
    stepQuantum: Int = .max,
    network: NetworkAccess = .none,
    capabilities: CapabilityAccess = .none
) -> RunResult {
    switch compileProgram(files: files, resources: resources) {
    case .rejected(let diagnostics):
        return RunResult(output: "", outcome: .rejected(diagnostics))
    case .compiled(let compiled):
        return execute(compiled, limits: limits, stepQuantum: stepQuantum, network: network, capabilities: capabilities)
    }
}

public func execute(
    _ compiled: CompiledProgram,
    limits: ResourceLimits = ResourceLimits(),
    stepQuantum: Int = .max,
    network: NetworkAccess = .none,
    capabilities: CapabilityAccess = .none
) -> RunResult {
    let machine = Machine(program: compiled.program, limits: limits)
    var scheduler = VirtualScheduler()
    var ledger = NetworkLedger()
    var capabilityLedger = CapabilityLedger()
    var seenHostData = SeenHostData()
    func finished(_ outcome: RunOutcome) -> RunResult {
        RunResult(
            output: machine.takeOutput(), outcome: outcome, networkRefusals: ledger.refusals, refusedRequestCount: ledger.refusedCount,
            capabilityRefusals: capabilityLedger.refusals, refusedCapabilityCount: capabilityLedger.refusedCount
        )
    }
    func trapped(_ trap: MachineTrap) -> RunResult {
        return finished(.trapped(RuntimeTrap(trap.reason, at: compiled.map.position(atUTF8Offset: trap.position), detail: trap.detail)))
    }
    while true {
        switch machine.run(stepQuantum: stepQuantum) {
        case .paused:
            continue
        case .completed:
            guard let task = machine.currentTask, task != mainTaskID else { return finished(.completed) }
            machine.finishCurrentTask()
        case .suspended:
            let task = machine.currentTask ?? mainTaskID
            if let job = machine.takePendingDecode() {
                guard machine.suspendCurrentTask() else { return trapped(MachineTrap(reason: .memoryLimitExceeded, position: 0)) }
                machine.completeDecode(job.perform())
                guard machine.beginTask(task, allowingSteps: machine.remainingSteps) else { return finished(.completed) }
                continue
            }
            let sleep = machine.pendingSleep
            let request = machine.takePendingRequest()
            let locationRequest = machine.takePendingLocationRequest()
            let hostDataRequest = machine.takePendingHostDataRequest()
            let hostActionRequest = machine.takePendingHostActionRequest()
            guard machine.suspendCurrentTask() else { return trapped(MachineTrap(reason: .memoryLimitExceeded, position: 0)) }
            if let request {
                if !machine.isTaskCancelled(task) {
                    machine.completeRequest(request.id, with: sendAndWait(request, access: network, ledger: &ledger, at: .now))
                }
                scheduler.enqueue(task)
            } else if let locationRequest {
                if !machine.isTaskCancelled(task) {
                    machine.answerLocationRequestAtOnce(locationRequest, with: answerAndWait(capabilities.location, ledger: &capabilityLedger))
                }
                scheduler.enqueue(task)
            } else if let hostDataRequest {
                if !machine.isTaskCancelled(task) {
                    machine.answerHostDataRequestAtOnce(hostDataRequest.id, with: answerHostDataAndWait(hostDataRequest, access: capabilities.hostData, manifest: capabilities.manifest, seen: &seenHostData, ledger: &capabilityLedger))
                }
                scheduler.enqueue(task)
            } else if let hostActionRequest {
                if !machine.isTaskCancelled(task) {
                    let answer = answerHostActionAndWait(hostActionRequest, access: capabilities.host, manifest: capabilities.manifest, ledger: &capabilityLedger)
                    machine.deliver(answer, to: hostActionRequest.id, of: hostActionRequest.kind, atOnce: true)
                }
                scheduler.enqueue(task)
            } else if machine.isTaskCancelled(task), machine.beginTask(task, allowingSteps: machine.remainingSteps) {
                continue
            } else {
                scheduler.sleep(task, nanoseconds: sleep)
            }
        case .trapped(let trap):
            return trapped(trap)
        }
        for task in machine.takeCreatedTasks() {
            scheduler.enqueue(task)
        }
        for task in machine.takeCancelledTasks() where machine.isTaskSuspended(task) {
            scheduler.wake(task)
        }
        guard let next = scheduler.next(), machine.beginTask(next, allowingSteps: machine.remainingSteps) else {
            return finished(.completed)
        }
    }
}

public enum ViewOutcome: Sendable {
    case rendered(ViewNode)
    case noRootView
    case trapped(RuntimeTrap)
}

public struct ViewResult: Sendable {
    public let output: String
    public let outcome: ViewOutcome
    public let leftover: LeakReport
}

public let defaultEventSteps = 50_000_000
public let defaultSlice = Duration.milliseconds(8)
private let sliceSteps = 1_000
private let decodedEntriesPerSlice = 20_000
private let sliceRestMilliseconds = 1
private let closedTrap = RuntimeTrap(reason: "the session was closed", line: 0)

@MainActor
private final class MainThreadIdle {
    var hasPassed = true
    private var sleepStart: ContinuousClock.Instant?
    private var sleepObserver: CFRunLoopObserver?

    nonisolated init() {}

    func awaitNext() {
        hasPassed = false
        sleepStart = nil
        stopObserving()
        let activities = CFRunLoopActivity.beforeWaiting.rawValue | CFRunLoopActivity.afterWaiting.rawValue
        let observer = CFRunLoopObserverCreateWithHandler(nil, activities, true, 0) { [weak self] observer, activity in
            MainActor.assumeIsolated {
                guard let self else {
                    CFRunLoopObserverInvalidate(observer)
                    return
                }
                if activity == .beforeWaiting {
                    self.sleepStart = .now
                } else if let start = self.sleepStart, ContinuousClock.now - start >= .milliseconds(sliceRestMilliseconds) {
                    self.hasPassed = true
                    self.stopObserving()
                }
            }
        }
        sleepObserver = observer
        CFRunLoopAddObserver(CFRunLoopGetMain(), observer, .commonModes)
    }

    private func stopObserving() {
        if let sleepObserver {
            CFRunLoopObserverInvalidate(sleepObserver)
        }
        sleepObserver = nil
    }
}

private struct OpenUpdate {
    var hasChanges = false
    var render: RenderInProgress?
}

private struct RenderInProgress {
    let serial: Int
    let groups: [BatchTransaction]
    let before: ViewNode?
    var group = 0
    var isCallInFlight = false

    init(serial: Int, groups: [BatchTransaction], before: ViewNode?) {
        self.serial = serial
        self.groups = groups
        self.before = before
    }

    var isFinalGroup: Bool {
        group >= groups.count - 1
    }

    var next: RenderInProgress {
        var next = self
        next.group += 1
        next.isCallInFlight = false
        return next
    }
}

enum RunEnd {
    case completed
    case suspended
    case trapped(RuntimeTrap)
}

public final class ProgramSession {
    let machine: Machine
    public let chrome: ProgramChrome
    public let packageResources: PackageResourceSet
    private let map: SourceMap
    private let eventSteps: Int
    private let stepQuantum: Int
    public private(set) var outcome: ViewOutcome = .noRootView
    private(set) var isHandling = false
    private(set) var isClosed = false
    private var batchEndWaiters: [CheckedContinuation<Void, Never>] = []
    private var publishedTransaction = BatchTransaction.plain
    private var intermediateSteps: [PublishStep] = []
    private var openUpdate: OpenUpdate?
    private var isDrivingARender = false
    private var renderSerial = 0
    public private(set) var rootViewRenders = 0
    private var sliceStart = ContinuousClock.now
    private let idleAfterBatch = MainThreadIdle()
    private var hostClock: ProgramClock?
    private var wakes: [Int: ScheduledWake] = [:]
    private var tasksByToken: [Int: Int] = [:]
    private var tokensByTask: [Int: Int] = [:]
    private var internalQueue: [ProgramEvent] = []
    private var isDrainingInternalQueue = false
    public var taskReady: (@MainActor (ProgramEvent) -> Void)?
    public var taskFinished: (@MainActor (Int) -> Void)?
    public var networkRefused: (@MainActor (NetworkRefusal) -> Void)?
    public var networkRefusals: [NetworkRefusal] { ledger.refusals }
    public var refusedRequestCount: Int { ledger.refusedCount }
    private var ledger = NetworkLedger()
    let networkAccess: NetworkAccess
    public var capabilityRefused: (@MainActor (CapabilityRefusal) -> Void)?
    public var capabilityRefusals: [CapabilityRefusal] { capabilityLedger.refusals }
    public var refusedCapabilityCount: Int { capabilityLedger.refusedCount }
    var capabilityLedger = CapabilityLedger()
    let capabilityAccess: CapabilityAccess
    var locationFlights: [Int: LocationFlight] = [:]
    var hostDataFlights: [Int: HostDataFlight] = [:]
    var hostActionFlights: [Int: HostActionFlight] = [:]
    var seenHostData = SeenHostData()
    var lastHostDataUpdateStart: Duration?
    private var imageLoadsInFlight = 0
    private var imageSlotWaiters: [ImageSlotWaiter] = []
    lazy var decodedImageBudget = DecodedImageBudget(limit: networkAccess.policy.limits.maximumDecodedImageBytes)
    private var defaultTransport: URLSessionTransport?
    private var requestsInFlight: [Int: (id: Int, cancellation: any NetworkCancellable)] = [:]
    private var waitingRequests: [(task: Int, request: NetworkRequestRecord)] = []
    private let settingsStore: (any ProgramSettingsStore)?
    let shapePaths = ShapePathCache()
    let lazyRowLedger = LazyRowLedger()
    private(set) var lazyRowBuildingInABatch: LazyRowRequest?
    private var settingsLedger = SettingsLedger()
    let timerHub = TimerHub()
    public var settingsFailures: [SettingsFailure] { settingsLedger.failures }

    public init(
        _ compiled: CompiledProgram,
        limits: ResourceLimits = ResourceLimits(),
        stepQuantum: Int = .max,
        eventSteps: Int = defaultEventSteps,
        network: NetworkAccess = .none,
        settings: (any ProgramSettingsStore)? = nil,
        capabilities: CapabilityAccess = .none,
        lazyRows: LazyRowMode = .eager,
        chrome: ProgramChrome = .platformDefault
    ) {
        self.chrome = chrome
        networkAccess = network
        capabilityAccess = capabilities
        settingsStore = settings
        machine = Machine(program: compiled.program, limits: limits)
        packageResources = compiled.packageResources
        machine.buildsLazyRowsOnDemand = lazyRows == .onDemand
        machine.drawsNavigationNatively = chrome == .native
        map = compiled.map
        self.eventSteps = eventSteps
        self.stepQuantum = stepQuantum
        let initialSettings = settings?.storedSettings() ?? [:]
        machine.initialSettings = initialSettings
        settingsLedger.persisted = initialSettings
        if let trap = trapOf(runToEnd()) ?? setUpRootView() {
            outcome = .trapped(trap)
        } else {
            evaluate()
        }
        persistSettings()
    }

    deinit {
        cancelAllRequests()
        for wake in wakes.values {
            wake.cancel()
        }
    }

    private func persistSettings() {
        guard settingsStore != nil, !isClosed else { return }
        settingsLedger.persist(machine.currentSettings(), into: settingsStore)
    }

    @MainActor
    public var clock: ProgramClock {
        get {
            if let hostClock { return hostClock }
            let made = HostClock()
            hostClock = made
            return made
        }
        set { hostClock = newValue }
    }

    public var liveTaskCount: Int {
        guard case .rendered = outcome, !isClosed else { return 0 }
        return machine.liveTaskCount + timerHub.connections.count
    }

    private func trapOf(_ end: RunEnd) -> RuntimeTrap? {
        switch end {
        case .completed: nil
        case .suspended: RuntimeTrap(reason: TrapReason.suspendedOutsideATask.message, line: 0, cause: .suspendedOutsideATask)
        case .trapped(let trap): trap
        }
    }

    private func setUpRootView() -> RuntimeTrap? {
        guard let function = machine.rootSetupFunction else { return nil }
        machine.beginCall(function: function)
        return trapOf(runToEnd())
    }

    private func runToEnd() -> RunEnd {
        while true {
            switch machine.run(stepQuantum: stepQuantum) {
            case .paused:
                continue
            case .completed:
                return .completed
            case .suspended:
                return .suspended
            case .trapped(let trap):
                return .trapped(runtimeTrap(trap))
            }
        }
    }

    private func runtimeTrap(_ trap: MachineTrap) -> RuntimeTrap {
        RuntimeTrap(trap.reason, at: map.position(atUTF8Offset: trap.position), detail: trap.detail)
    }

    func runtimeShapeTrap(_ trap: MachineTrap) -> RuntimeTrap {
        runtimeTrap(trap)
    }

    private var interruption: RuntimeTrap? {
        isClosed ? closedTrap : shapePaths.failure
    }

    func stopForShapeFailure(_ trap: RuntimeTrap) {
        guard shapePaths.failure == nil else { return }
        shapePaths.failure = trap
        guard !isHandling, case .rendered = outcome else { return }
        outcome = .trapped(trap)
        closeUpdate()
        cancelAllRequests()
        let tokens = releaseTaskBookkeeping()
        if let finished = taskFinished, !tokens.isEmpty, Thread.isMainThread {
            MainActor.assumeIsolated { tokens.forEach(finished) }
        }
    }

    var isDrawingShapes: Bool {
        guard !isClosed, case .rendered = outcome else { return false }
        return true
    }

    func machineShapePath(action: Int, in rect: ShapeRect, allowingSteps allowance: Int) -> (result: ShapePathResult, steps: Int) {
        machine.shapePath(action: action, in: rect, allowingSteps: allowance)
    }

    func machineCanvasDrawing(action: Int, width: Double, height: Double, allowingSteps allowance: Int) -> (result: CanvasDrawResult, steps: Int) {
        machine.canvasDrawing(action: action, width: width, height: height, allowingSteps: allowance)
    }

    public var failure: ProgramFailure? {
        guard case .trapped(let trap) = outcome else { return nil }
        return trap.failure
    }

    @MainActor
    private func restIfDue(_ slice: Duration) async {
        guard ContinuousClock.now - sliceStart >= slice else { return }
        await withCheckedContinuation { (resumed: CheckedContinuation<Void, Never>) in
            DispatchQueue.main.asyncAfter(deadline: .now() + .milliseconds(sliceRestMilliseconds)) {
                resumed.resume()
            }
        }
        sliceStart = ContinuousClock.now
    }

    @MainActor
    private func restartSliceAfterIdleTime() {
        guard idleAfterBatch.hasPassed else { return }
        sliceStart = ContinuousClock.now
    }

    @MainActor
    private func runInSlices(_ slice: Duration) async -> RunEnd {
        while true {
            switch machine.run(stepQuantum: min(stepQuantum, sliceSteps)) {
            case .paused:
                await restIfDue(slice)
                if let stopped = interruption { return .trapped(stopped) }
            case .completed:
                return .completed
            case .suspended:
                return .suspended
            case .trapped(let trap):
                return .trapped(runtimeTrap(trap))
            }
        }
    }

    @MainActor
    private func buildLazyRowsWaitingForABatch(_ slice: Duration) async -> RuntimeTrap? {
        await restIfDue(.zero)
        for request in machine.lazyRowsWaitingForABatch {
            guard machine.lazyRowStillWaits(request), let frame = machine.beginLazyRowBuild(request, allowingSteps: eventSteps) else { continue }
            lazyRowBuildingInABatch = request
            let finished = await runLazyRowInSlices(slice)
            lazyRowBuildingInABatch = nil
            guard let status = finished else {
                _ = machine.finishLazyRowBuild(frame, status: .paused)
                return interruption
            }
            switch machine.finishLazyRowBuild(frame, status: status) {
            case .built:
                lazyRowLedger.builds += 1
                lazyRowLedger.deferredDuringABatch = true
            case .refused:
                continue
            case .failed(let trap, _):
                return runtimeTrap(trap)
            }
        }
        return nil
    }

    @MainActor
    private func runLazyRowInSlices(_ slice: Duration) async -> MachineStatus? {
        while true {
            let status = machine.run(stepQuantum: min(stepQuantum, sliceSteps))
            guard case .paused = status else { return status }
            await restIfDue(slice)
            if interruption != nil { return nil }
        }
    }

    @MainActor
    private func runCode(_ slice: Duration) async -> RuntimeTrap? {
        trapOf(await runInSlices(slice))
    }

    @MainActor
    public func handle(_ events: [ProgramEvent], slice: Duration = defaultSlice) async -> ViewOutcome {
        guard case .rendered = outcome, !isHandling, !isClosed else { return outcome }
        if case .changed = await run(events, slice: slice) {
            _ = await renderUpdate(slice: slice)
        }
        return outcome
    }

    public var hasPendingUpdate: Bool {
        openUpdate != nil
    }

    @MainActor
    public func run(_ events: [ProgramEvent], slice: Duration = defaultSlice) async -> BatchRun {
        guard case .rendered = outcome, !isClosed else { return .stopped }
        guard !isHandling, openUpdate?.render == nil else { return .busy }
        if openUpdate == nil, writesOnlyHeldValues(events) {
            return .unchanged
        }
        isHandling = true
        restartSliceAfterIdleTime()
        defer { finishHandling() }
        publishedTransaction = .plain
        intermediateSteps = []
        if !events.contains(where: \.keepsRemovedActions) {
            machine.releaseRemovedActions()
        }
        if openUpdate == nil {
            machine.startIntermediateActionBatch()
            machine.beginWriteTracking()
            openUpdate = OpenUpdate()
        } else {
            machine.resumeWriteTracking()
        }
        guard let changed = await runEvents(events, slice: slice) else { return .stopped }
        machine.suspendWriteTracking()
        if changed {
            openUpdate?.hasChanges = true
        }
        guard openUpdate?.hasChanges == true else {
            closeUpdate()
            return .unchanged
        }
        return .changed(groups: machine.animationGroups)
    }

    private func writesOnlyHeldValues(_ events: [ProgramEvent]) -> Bool {
        !events.isEmpty && events.allSatisfy { event in
            guard case .write(let index, let value) = event else { return false }
            return machine.bindingHolds(index, value)
        }
    }

    @MainActor
    private func runEvents(_ events: [ProgramEvent], slice: Duration) async -> Bool? {
        var changed = false
        var buildsWaitingLazyRows = false
        var previousEventCanAnimateAWrite = false
        for (position, event) in events.enumerated() {
            if !(event.isHostWrite && previousEventCanAnimateAWrite) {
                machine.resetTransactionScope()
            }
            previousEventCanAnimateAWrite = !event.isHostWrite
            switch event {
            case .action(let index), .bindingCommit(let index), .unattendedAction(let index), .systemAction(let index):
                guard machine.beginAction(index, allowingSteps: eventSteps, afterRemoval: event == .unattendedAction(index)) else {
                    if machine.isExpiredChangeCallback(index) {
                        return stopRun(RuntimeTrap(reason: TrapReason.changeCallbackExpired.message, line: 0, cause: .changeCallbackExpired))
                    }
                    continue
                }
                changed = true
                if let trap = await runCode(slice) {
                    return stopRun(trap)
                }
            case .gestureAction(let index, let payload):
                machine.currentGesturePayload = payload
                guard machine.beginAction(index, allowingSteps: eventSteps) else { continue }
                changed = true
                if let trap = await runCode(slice) {
                    return stopRun(trap)
                }
            case .listEdit(let edit):
                guard machine.hasAction(edit.commit), case .rendered(let tree) = outcome, let offsets = edit.offsets(in: tree),
                      machine.beginAction(edit.commit, allowingSteps: eventSteps) else { continue }
                machine.writeListEditOffsets(offsets)
                changed = true
                if let trap = await runCode(slice) {
                    return stopRun(trap)
                }
            case .actionGroup(let indexes):
                guard indexes.allSatisfy(machine.hasAction) else { continue }
                for index in indexes where machine.beginAction(index, allowingSteps: eventSteps) {
                    changed = true
                    if let trap = await runCode(slice) {
                        return stopRun(trap)
                    }
                }
            case .write(let index, let value):
                switch machine.writeBinding(index, value) {
                case .ignored, .unchanged:
                    continue
                case .exceededMemory:
                    return stopRun(RuntimeTrap(reason: TrapReason.memoryLimitExceeded.message, line: 0, cause: .memoryLimitExceeded))
                case .trapped(let trap):
                    return stopRun(runtimeTrap(trap))
                case .written:
                    changed = true
                }
            case .startTask(let action, let token):
                guard machine.liveTaskCount < maximumLiveTasks else {
                    taskFinished?(token)
                    return stopRun(RuntimeTrap(reason: TrapReason.tooManyTasks.message, line: 0, cause: .tooManyTasks))
                }
                guard let task = machine.makeTask(fromAction: action) else {
                    taskFinished?(token)
                    if machine.isExpiredChangeCallback(action) {
                        return stopRun(RuntimeTrap(reason: TrapReason.changeCallbackExpired.message, line: 0, cause: .changeCallbackExpired))
                    }
                    continue
                }
                tasksByToken[token] = task
                tokensByTask[task] = token
                changed = true
                if let trap = await runTask(task, slice: slice) {
                    return stopRun(trap)
                }
            case .resumeTask(let task):
                wakes[task] = nil
                guard machine.hasTask(task), !machine.isTaskRunning(task) else { continue }
                changed = true
                if let trap = await runTask(task, slice: slice) {
                    return stopRun(trap)
                }
            case .cancelTask(let token):
                guard let task = tasksByToken[token] else { continue }
                machine.cancelTask(task)
            case .renderLazyRows:
                buildsWaitingLazyRows = true
            case .timerTick(let key):
                switch beginTimerTick(key) {
                case .skip:
                    continue
                case .stop(let trap):
                    return stopRun(trap)
                case .run(let action):
                    guard machine.beginAction(action, allowingSteps: eventSteps, afterRemoval: true) else { continue }
                    changed = true
                    if let trap = await runCode(slice) {
                        return stopRun(trap)
                    }
                }
            }
            scheduleTaskChanges()
            if position < events.count - 1 {
                await restIfDue(slice)
            }
            if let stopped = interruption {
                return stopRun(stopped)
            }
        }
        scheduleTaskChanges()
        if let stopped = interruption {
            return stopRun(stopped)
        }
        if !changed, buildsWaitingLazyRows, let trap = await buildLazyRowsWaitingForABatch(slice) {
            return stopRun(trap)
        }
        return changed
    }

    @MainActor
    private func stopRun(_ trap: RuntimeTrap) -> Bool? {
        _ = stop(trap)
        return nil
    }

    @MainActor
    public func renderUpdateInPlace() -> UpdateRender {
        if let blocked = beginRender() { return blocked }
        return advanceRender(until: sliceStart + defaultSlice)
    }

    @MainActor
    public func renderUpdate(slice: Duration = defaultSlice) async -> UpdateRender {
        if let blocked = beginRender() { return blocked }
        guard let driven = openUpdate?.render?.serial else { return .nothingPending }
        isDrivingARender = true
        defer { isDrivingARender = false }
        while true {
            let step = advanceRender(until: sliceStart + slice)
            guard case .paused = step else { return step }
            await restIfDue(slice)
            guard let render = openUpdate?.render, render.serial == driven else { return .nothingPending }
            if let stopped = interruption {
                return failRender(render, stopped)
            }
        }
    }

    @MainActor
    private func beginRender() -> UpdateRender? {
        guard case .rendered = outcome, !isClosed else { return .stopped }
        guard var update = openUpdate else { return .nothingPending }
        guard update.render == nil else { return nil }
        guard !isHandling else { return .busy }
        isHandling = true
        restartSliceAfterIdleTime()
        publishedTransaction = .plain
        intermediateSteps = []
        renderSerial += 1
        update.render = RenderInProgress(serial: renderSerial, groups: machine.finishWriteTracking(), before: renderedNode)
        openUpdate = update
        return nil
    }

    @MainActor
    private func advanceRender(until deadline: ContinuousClock.Instant) -> UpdateRender {
        guard let function = machine.rootViewFunction else { return completeRender() }
        while var render = openUpdate?.render {
            if !render.isCallInFlight {
                startRendering(render, function: function)
                render.isCallInFlight = true
                openUpdate?.render = render
            }
            switch machine.run(stepQuantum: min(stepQuantum, sliceSteps)) {
            case .paused:
                if let stopped = interruption {
                    return failRender(render, stopped)
                }
                if ContinuousClock.now >= deadline {
                    return .paused
                }
            case .completed:
                if let finished = finishRenderedGroup(render) {
                    return finished
                }
            case .suspended:
                return failRender(render, RuntimeTrap(reason: TrapReason.suspendedOutsideATask.message, line: 0, cause: .suspendedOutsideATask))
            case .trapped(let trap):
                return failRender(render, runtimeTrap(trap))
            }
        }
        return completeRender()
    }

    private func startRendering(_ render: RenderInProgress, function: Int) {
        if render.isFinalGroup {
            if render.groups.count > 1 {
                machine.applyFinalState()
            }
            publishedTransaction = render.groups.last ?? .plain
        } else {
            machine.applyState(afterGroup: render.group)
        }
        machine.allowSteps(eventSteps)
        machine.beginCall(function: function)
        rootViewRenders += 1
    }

    @MainActor
    private func finishRenderedGroup(_ render: RenderInProgress) -> UpdateRender? {
        guard render.isFinalGroup else {
            guard let view = machine.takeIntermediateViewResult(), machine.viewTreeProblem == nil else {
                machine.applyFinalState()
                finishEvaluation(nil)
                return completeRender()
            }
            intermediateSteps.append(PublishStep(node: view, transaction: render.groups[render.group]))
            openUpdate?.render = render.next
            return nil
        }
        finishEvaluation(nil)
        if let trap = presentationChangeWithinTheAction(before: render.before) {
            _ = stop(trap)
        }
        scheduleTaskChanges()
        return completeRender()
    }

    @MainActor
    private func failRender(_ render: RenderInProgress, _ trap: RuntimeTrap) -> UpdateRender {
        if render.isFinalGroup {
            finishEvaluation(trap)
            scheduleTaskChanges()
        } else {
            machine.applyFinalState()
            _ = stop(trap)
        }
        return completeRender()
    }

    @MainActor
    private func completeRender() -> UpdateRender {
        closeUpdate()
        finishHandling()
        guard case .rendered(let node) = outcome else { return .stopped }
        return .rendered(RenderedUpdate(publication: Publication(steps: intermediateSteps, transaction: publishedTransaction), node: node))
    }

    private func closeUpdate() {
        guard openUpdate != nil else { return }
        machine.releaseWriteLog()
        openUpdate = nil
    }

    private func settleOpenUpdate() {
        guard openUpdate != nil, !isHandling, Thread.isMainThread else { return }
        let relay = SessionRelay(self)
        MainActor.assumeIsolated { _ = relay.session?.renderUpdateToEnd() }
    }

    @MainActor
    private func renderUpdateToEnd() -> UpdateRender {
        if let blocked = beginRender() { return blocked }
        while true {
            let step = advanceRender(until: .now + .seconds(3600))
            guard case .paused = step else { return step }
        }
    }

    private var renderedNode: ViewNode? {
        if case .rendered(let node) = outcome { return node }
        return nil
    }

    private func presentationChangeWithinTheAction(before: ViewNode?) -> RuntimeTrap? {
        guard let final = renderedNode, presentsDifferentlyWithinTheAction(before: before, steps: intermediateSteps, final: final) else { return nil }
        intermediateSteps = []
        return RuntimeTrap(reason: TrapReason.presentationChangedWithinAnAction.message, line: 0, cause: .presentationChangedWithinAnAction)
    }

    @MainActor
    private func stop(_ trap: RuntimeTrap) -> ViewOutcome {
        outcome = .trapped(trap)
        closeUpdate()
        cancelAllRequests()
        cancelWakes()
        return outcome
    }

    @MainActor
    private func runTask(_ task: Int, slice: Duration) async -> RuntimeTrap? {
        guard machine.beginTask(task, allowingSteps: eventSteps) else { return nil }
        while true {
            switch await runInSlices(slice) {
            case .completed:
                machine.finishCurrentTask()
                finishTask(task)
                return nil
            case .suspended:
                if let job = machine.takePendingDecode() {
                    guard machine.suspendCurrentTask() else {
                        finishTask(task)
                        return RuntimeTrap(reason: TrapReason.memoryLimitExceeded.message, line: 0, cause: .memoryLimitExceeded)
                    }
                    let result = await decodedAwayFromTheMainThread(job)
                    if let stopped = interruption { return stopped }
                    sliceStart = ContinuousClock.now
                    machine.completeDecode(result)
                    while !machine.prepareDecodedTape(entries: decodedEntriesPerSlice) {
                        await restIfDue(slice)
                        if let stopped = interruption { return stopped }
                    }
                    guard machine.beginTask(task, allowingSteps: machine.remainingSteps) else {
                        finishTask(task)
                        return nil
                    }
                    continue
                }
                let sleep = machine.pendingSleep
                let request = machine.takePendingRequest()
                let locationRequest = machine.takePendingLocationRequest()
                let hostDataRequest = machine.takePendingHostDataRequest()
                let hostActionRequest = machine.takePendingHostActionRequest()
                guard machine.suspendCurrentTask() else {
                    finishTask(task)
                    return RuntimeTrap(reason: TrapReason.memoryLimitExceeded.message, line: 0, cause: .memoryLimitExceeded)
                }
                if let request {
                    beginRequest(request, for: task)
                    return nil
                }
                if let locationRequest {
                    beginLocationRequest(locationRequest, for: task)
                    return nil
                }
                if let hostDataRequest {
                    beginHostDataRequest(hostDataRequest, for: task)
                    return nil
                }
                if let hostActionRequest {
                    beginHostActionRequest(hostActionRequest, for: task)
                    return nil
                }
                let delay: Duration = machine.isTaskCancelled(task) ? .zero : .nanoseconds(sleep)
                wakes[task] = clock.schedule(after: delay) { [weak self] in
                    self?.deliver(.resumeTask(task))
                }
                return nil
            case .trapped(let trap):
                finishTask(task)
                return trap
            }
        }
    }

    @MainActor
    private func decodedAwayFromTheMainThread(_ job: JSONDecodeJob) async -> JSONDecodeResult {
        await withCheckedContinuation { (finished: CheckedContinuation<JSONDecodeResult, Never>) in
            job.start { result in finished.resume(returning: result) }
        }
    }

    @MainActor
    private func finishTask(_ task: Int) {
        wakes[task]?.cancel()
        wakes[task] = nil
        guard let token = tokensByTask.removeValue(forKey: task) else { return }
        tasksByToken[token] = nil
        taskFinished?(token)
    }

    @MainActor
    private func scheduleTaskChanges() {
        for task in machine.takeCreatedTasks() {
            deliver(.resumeTask(task))
        }
        for task in machine.takeCancelledTasks() where machine.isTaskSuspended(task) {
            wakes[task]?.cancel()
            wakes[task] = nil
            cancelRequest(of: task)
            deliver(.resumeTask(task))
        }
    }

    @MainActor
    func wakeAtOnce(_ task: Int) {
        wakes[task] = clock.schedule(after: .zero) { [weak self] in
            self?.deliver(.resumeTask(task))
        }
    }

    @MainActor
    private func beginRequest(_ request: NetworkRequestRecord, for task: Int) {
        guard !machine.isTaskCancelled(task) else {
            wakeAtOnce(task)
            return
        }
        if let refusal = admit(request) {
            networkRefused?(refusal)
            machine.completeRequest(request.id, with: .failure(refusedRequestCode))
            wakeAtOnce(task)
            return
        }
        guard hasFreeNetworkSlot else {
            waitingRequests.append((task, request))
            return
        }
        send(request, for: task)
    }

    var isSessionClosed: Bool { isClosed }

    @MainActor
    func admitImageRequest(_ record: NetworkRequestRecord) -> NetworkRefusal? {
        admit(record)
    }

    private func admit(_ record: NetworkRequestRecord) -> NetworkRefusal? {
        ledger.admit(record, policy: networkAccess.policy)
    }

    @MainActor
    func imageTransport() -> (any NetworkTransport)? {
        networkAccess.transport ?? sessionTransport()
    }

    @MainActor
    func recordRefusal(_ url: String, _ reason: NetworkRefusalReason) {
        refuse(url, reason)
    }

    private var hasFreeNetworkSlot: Bool {
        requestsInFlight.count + imageLoadsInFlight < networkAccess.policy.limits.maximumConcurrentRequests
    }

    @MainActor
    func waitForImageSlot() async -> Bool {
        if isClosed { return false }
        if hasFreeNetworkSlot, imageSlotWaiters.isEmpty, waitingRequests.isEmpty {
            imageLoadsInFlight += 1
            return true
        }
        let waiter = ImageSlotWaiter()
        imageSlotWaiters.append(waiter)
        return await withTaskCancellationHandler {
            await withCheckedContinuation { waiter.answer(with: $0) }
        } onCancel: {
            waiter.resolve(false)
        }
    }

    @MainActor
    func finishImageSlot() {
        imageLoadsInFlight -= 1
        startWaitingRequests()
    }

    @MainActor
    private func refuse(_ url: String, _ reason: NetworkRefusalReason) {
        let refusal = ledger.refuse(url, reason, policy: networkAccess.policy)
        networkRefused?(refusal)
    }

    @MainActor
    private func send(_ record: NetworkRequestRecord, for task: Int) {
        let policy = networkAccess.policy
        guard let request = networkRequest(from: record), let transport = networkAccess.transport ?? sessionTransport() else {
            machine.completeRequest(record.id, with: .failure(.badURL))
            wakeAtOnce(task)
            return
        }
        let relay = SessionRelay(self)
        let redirects = RedirectLog()
        let id = record.id
        let cancellation = transport.send(request, limits: policy.limits, allowsRedirect: { url in
            let allowed = policy.refusal(for: url.absoluteString) == nil
            if !allowed { redirects.record(url) }
            return allowed
        }) { response in
            let result = networkResult(of: response)
            DispatchQueue.main.async {
                MainActor.assumeIsolated {
                    relay.session?.requestFinished(task: task, id: id, result: result, redirects: redirects.urls)
                }
            }
        }
        if requestsInFlight[task] == nil, machine.isTaskSuspended(task) {
            requestsInFlight[task] = (id, cancellation)
        }
    }

    @MainActor
    private func sessionTransport() -> URLSessionTransport? {
        if let defaultTransport { return defaultTransport }
        let made = URLSessionTransport(limits: networkAccess.policy.limits)
        defaultTransport = made
        return made
    }

    @MainActor
    fileprivate func requestFinished(task: Int, id: Int, result: NetworkResult, redirects: [URL]) {
        guard !isClosed, requestsInFlight[task]?.id == id else { return }
        requestsInFlight[task] = nil
        for url in redirects {
            refuse(url.absoluteString, .redirectNotAllowed(url.absoluteString))
        }
        machine.completeRequest(id, with: result)
        deliver(.resumeTask(task))
        startWaitingRequests()
    }

    @MainActor
    private func startWaitingRequests() {
        while hasFreeNetworkSlot, !waitingRequests.isEmpty {
            let next = waitingRequests.removeFirst()
            send(next.request, for: next.task)
        }
        while hasFreeNetworkSlot, !imageSlotWaiters.isEmpty {
            if imageSlotWaiters.removeFirst().resolve(true) {
                imageLoadsInFlight += 1
            }
        }
    }

    @MainActor
    private func cancelRequest(of task: Int) {
        cancelLocationRequest(of: task)
        cancelHostDataRequest(of: task)
        cancelHostActionRequest(of: task)
        if let flight = requestsInFlight.removeValue(forKey: task) {
            flight.cancellation.cancel()
            machine.discardRequest(flight.id)
        }
        waitingRequests.removeAll { $0.task == task }
        startWaitingRequests()
    }

    private func cancelAllRequests() {
        cancelAllLocationRequests()
        cancelAllHostDataRequests()
        cancelAllHostActionRequests()
        for flight in requestsInFlight.values {
            flight.cancellation.cancel()
        }
        requestsInFlight = [:]
        waitingRequests = []
        let waiters = imageSlotWaiters
        imageSlotWaiters = []
        waiters.forEach { $0.resolve(false) }
        defaultTransport?.invalidate()
        defaultTransport = nil
    }

    @MainActor
    public func startPendingTasks() {
        guard case .rendered = outcome, !isClosed else { return }
        scheduleTaskChanges()
        timerHub.mayStart = true
        updateTimers()
    }

    var isShowingProgram: Bool {
        guard !isClosed, case .rendered = outcome else { return false }
        return true
    }

    @MainActor
    func deliverResume(_ task: Int) {
        deliver(.resumeTask(task))
    }

    @MainActor
    func deliverTimerTick(_ key: Int) {
        deliver(.timerTick(key: key))
    }

    @MainActor
    private func deliver(_ event: ProgramEvent) {
        guard !isClosed else { return }
        if let taskReady {
            taskReady(event)
            return
        }
        internalQueue.append(event)
        guard !isDrainingInternalQueue else { return }
        isDrainingInternalQueue = true
        Task { @MainActor [weak self] in
            await self?.drainInternalQueue()
        }
    }

    @MainActor
    private func drainInternalQueue() async {
        defer { isDrainingInternalQueue = false }
        while !internalQueue.isEmpty, !isClosed {
            guard !isHandling else {
                await Task.yield()
                continue
            }
            let batch = internalQueue
            internalQueue = []
            _ = await handle(batch)
        }
    }

    @MainActor
    private func cancelWakes() {
        for token in releaseTaskBookkeeping() {
            taskFinished?(token)
        }
    }

    private func releaseTaskBookkeeping() -> [Int] {
        for wake in wakes.values {
            wake.cancel()
        }
        wakes = [:]
        timerHub.cancelAll()
        let tokens = Array(tasksByToken.keys)
        tasksByToken = [:]
        tokensByTask = [:]
        internalQueue = []
        return tokens
    }

    public func takeTransaction() -> BatchTransaction {
        defer { publishedTransaction = .plain }
        return publishedTransaction
    }

    public func takePublication() -> Publication {
        let steps = takeIntermediateSteps()
        return Publication(steps: steps, transaction: takeTransaction())
    }

    public func takeIntermediateSteps() -> [PublishStep] {
        defer { intermediateSteps = [] }
        return intermediateSteps
    }

    @MainActor
    private func finishHandling() {
        lazyRowLedger.completedBatches += 1
        if !isClosed {
            machine.freeLazyRowsReleasedDuringABatch()
        }
        updateTimers()
        persistSettings()
        idleAfterBatch.awaitNext()
        isHandling = false
        if isClosed {
            machine.releaseAllValues()
        } else {
            scheduleLazyRowSweep()
        }
        let waiters = batchEndWaiters
        batchEndWaiters = []
        waiters.forEach { $0.resume() }
    }

    private func evaluate() {
        guard let function = machine.rootViewFunction else {
            outcome = .noRootView
            return
        }
        machine.beginCall(function: function)
        rootViewRenders += 1
        finishEvaluation(trapOf(runToEnd()))
    }

    private func finishEvaluation(_ trap: RuntimeTrap?) {
        if let trap {
            outcome = .trapped(trap)
        } else if let view = machine.takeViewResult(), machine.viewTreeProblem == nil {
            outcome = .rendered(view)
        } else if let problem = machine.viewTreeProblem {
            outcome = .trapped(RuntimeTrap(problem, at: map.position(atUTF8Offset: machine.viewTreeProblemPosition)))
        } else {
            outcome = .noRootView
        }
    }

    @discardableResult
    public func perform(action index: Int) -> ViewOutcome {
        settleOpenUpdate()
        guard case .rendered = outcome, !isHandling, !isClosed, machine.beginAction(index, allowingSteps: eventSteps) else { return outcome }
        intermediateSteps = []
        machine.startIntermediateActionBatch()
        machine.beginWriteTracking()
        defer { machine.releaseWriteLog() }
        if let trap = trapOf(runToEnd()) {
            outcome = .trapped(trap)
        } else {
            evaluateEachGroup(machine.finishWriteTracking())
        }
        return outcome
    }

    private func evaluateEachGroup(_ groups: [BatchTransaction]) {
        guard let function = machine.rootViewFunction else {
            outcome = .noRootView
            return
        }
        for group in groups.indices.dropLast() {
            machine.applyState(afterGroup: group)
            machine.allowSteps(eventSteps)
            machine.beginCall(function: function)
            rootViewRenders += 1
            if let trap = trapOf(runToEnd()) {
                machine.applyFinalState()
                outcome = .trapped(trap)
                return
            }
            guard let view = machine.takeIntermediateViewResult(), machine.viewTreeProblem == nil else {
                machine.applyFinalState()
                finishEvaluation(nil)
                return
            }
            intermediateSteps.append(PublishStep(node: view, transaction: groups[group]))
        }
        if groups.count > 1 {
            machine.applyFinalState()
        }
        publishedTransaction = groups.last ?? .plain
        machine.allowSteps(eventSteps)
        let before = renderedNode
        evaluate()
        if let trap = presentationChangeWithinTheAction(before: before) {
            outcome = .trapped(trap)
        }
    }

    @discardableResult
    public func write(binding index: Int, _ value: ViewArgument) -> ViewOutcome {
        settleOpenUpdate()
        guard case .rendered = outcome, !isHandling, !isClosed, !machine.bindingHolds(index, value) else { return outcome }
        intermediateSteps = []
        machine.startIntermediateActionBatch()
        machine.beginWriteTracking()
        defer { machine.releaseWriteLog() }
        switch machine.writeBinding(index, value) {
        case .ignored, .unchanged:
            return outcome
        case .exceededMemory:
            outcome = .trapped(RuntimeTrap(reason: TrapReason.memoryLimitExceeded.message, line: 0, cause: .memoryLimitExceeded))
        case .trapped(let trap):
            outcome = .trapped(runtimeTrap(trap))
        case .written:
            evaluateEachGroup(machine.finishWriteTracking())
        }
        return outcome
    }

    public func takeOutput() -> String {
        machine.takeOutput()
    }

    public var liveObjects: Int {
        machine.heapStatistics.liveObjects
    }

    public func close() -> LeakReport {
        isClosed = true
        outcome = .trapped(closedTrap)
        cancelAllRequests()
        let tokens = releaseTaskBookkeeping()
        if let finished = taskFinished, !tokens.isEmpty, Thread.isMainThread {
            MainActor.assumeIsolated { tokens.forEach(finished) }
        }
        if isHandling, openUpdate?.render != nil, !isDrivingARender, Thread.isMainThread {
            let relay = SessionRelay(self)
            MainActor.assumeIsolated { relay.session?.abandonPausedRender() }
        }
        if !isHandling {
            closeUpdate()
            machine.releaseAllValues()
        }
        let statistics = machine.heapStatistics
        return LeakReport(liveObjects: statistics.liveObjects, liveBytes: statistics.liveBytes)
    }

    @MainActor
    private func abandonPausedRender() {
        closeUpdate()
        finishHandling()
    }

    public var isHandlingABatch: Bool {
        isHandling
    }

    @MainActor
    public func closeAfterTheBatch() async -> LeakReport {
        let report = close()
        guard isHandling else { return report }
        await withCheckedContinuation { batchEndWaiters.append($0) }
        let statistics = machine.heapStatistics
        return LeakReport(liveObjects: statistics.liveObjects, liveBytes: statistics.liveBytes)
    }
}

public func evaluateRootView(
    _ compiled: CompiledProgram,
    limits: ResourceLimits = ResourceLimits(),
    stepQuantum: Int = .max,
    lazyRows: LazyRowMode = .eager
) -> ViewResult {
    let session = ProgramSession(compiled, limits: limits, stepQuantum: stepQuantum, lazyRows: lazyRows)
    let output = session.takeOutput()
    let outcome = session.outcome
    return ViewResult(output: output, outcome: outcome, leftover: session.close())
}

public func evaluateRootView<Drawn>(
    _ compiled: CompiledProgram,
    limits: ResourceLimits = ResourceLimits(),
    drawing draw: (ViewOutcome, ProgramSession) -> Drawn
) -> (result: ViewResult, drawn: Drawn) {
    let session = ProgramSession(compiled, limits: limits, lazyRows: .onDemand)
    let drawn = draw(session.outcome, session)
    let output = session.takeOutput()
    let outcome = session.outcome
    return (ViewResult(output: output, outcome: outcome, leftover: session.close()), drawn)
}

public struct LeakReport: Sendable, Equatable {
    public let liveObjects: Int
    public let liveBytes: Int

    public init(liveObjects: Int, liveBytes: Int) {
        self.liveObjects = liveObjects
        self.liveBytes = liveBytes
    }
}

public func measureLeaks(source: String) -> LeakReport? {
    guard case .compiled(let compiled) = compileProgram(source: source) else { return nil }
    return measureLeaks(compiled)
}

public func measureLeaks(files: [SourceFile], resources: PackageResourceSet = .none) -> LeakReport? {
    guard case .compiled(let compiled) = compileProgram(files: files, resources: resources) else { return nil }
    return measureLeaks(compiled)
}

private func measureLeaks(_ compiled: CompiledProgram) -> LeakReport? {
    let machine = Machine(program: compiled.program)
    _ = machine.run()
    machine.releaseAllValues()
    let statistics = machine.heapStatistics
    return LeakReport(liveObjects: statistics.liveObjects, liveBytes: statistics.liveBytes)
}

private final class SessionRelay: @unchecked Sendable {
    weak var session: ProgramSession?

    init(_ session: ProgramSession) {
        self.session = session
    }
}

extension ProgramSession {
    public func takeNativeDismissRequests() -> [Int] {
        machine.takeNativeDismissRequests()
    }

    @MainActor public var updates: ProgramUpdates {
        ProgramUpdates(
            run: { events in await self.run(events) },
            renderInPlace: { self.renderUpdateInPlace() },
            render: { await self.renderUpdate() },
            chrome: chrome,
            takeNativeDismissRequests: { self.takeNativeDismissRequests() }
        )
    }
}

private extension Array where Element == String {
    var firstRepeated: String? {
        var seen: Set<String> = []
        return first { !seen.insert($0).inserted }
    }
}
