import EngineBytecode
import EngineCompile
import Foundation
import EngineParse
import EngineResolve
import EngineVM

@_exported import struct EngineDiagnostics.Diagnostic
@_exported import enum EngineDiagnostics.DiagnosticCode
@_exported import struct EngineDiagnostics.SourceMap
@_exported import struct EngineResolve.SystemVersion
@_exported import struct EngineVM.ResourceLimits
@_exported import struct EngineVM.ViewNode
@_exported import enum EngineVM.ViewArgument
@_exported import enum EngineVM.ProgramEvent

public struct RuntimeTrap: Sendable {
    public let reason: String
    public let line: Int
}

public enum RunOutcome: Sendable {
    case completed
    case trapped(RuntimeTrap)
    case rejected([Diagnostic])
}

public struct RunResult: Sendable {
    public let output: String
    public let outcome: RunOutcome
}

public struct CompiledProgram: Sendable {
    let program: Program
    let map: SourceMap

    public var hasRootView: Bool {
        program.rootView != nil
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
}

private final class CompilationResultBox: @unchecked Sendable {
    var result: (CompileResult, CompileTimings)?
}

public func compileProgram(source: String, system: SystemVersion = .current) -> CompileResult {
    compileProgramTimed(source: source, system: system).result
}

public func compileProgramTimed(source: String, system: SystemVersion = .current) -> (result: CompileResult, timings: CompileTimings) {
    let box = CompilationResultBox()
    let finished = DispatchSemaphore(value: 0)
    let thread = Thread {
        box.result = compileOnCurrentThread(source: source, system: min(system, .current))
        finished.signal()
    }
    thread.stackSize = compilationStackBytes
    thread.start()
    finished.wait()
    return box.result ?? (.rejected([]), CompileTimings(parse: .zero, resolve: .zero, emit: .zero))
}

private func compileOnCurrentThread(source: String, system: SystemVersion) -> (CompileResult, CompileTimings) {
    let start = ContinuousClock.now
    let parsed = parse(source: source)
    let parsedAt = ContinuousClock.now
    guard parsed.diagnostics.isEmpty else {
        return (.rejected(parsed.diagnostics), CompileTimings(parse: parsedAt - start, resolve: .zero, emit: .zero))
    }
    let resolution = resolve(parsed, system: system)
    let resolvedAt = ContinuousClock.now
    guard let resolved = resolution.program else {
        return (.rejected(resolution.diagnostics), CompileTimings(parse: parsedAt - start, resolve: resolvedAt - parsedAt, emit: .zero))
    }
    let compilation = compile(resolved, map: parsed.map)
    let timings = CompileTimings(parse: parsedAt - start, resolve: resolvedAt - parsedAt, emit: ContinuousClock.now - resolvedAt)
    guard let program = compilation.program else { return (.rejected(compilation.diagnostics), timings) }
    return (.compiled(CompiledProgram(program: program, map: parsed.map)), timings)
}

public func runProgram(source: String, limits: ResourceLimits = ResourceLimits(), stepQuantum: Int = .max) -> RunResult {
    switch compileProgram(source: source) {
    case .rejected(let diagnostics):
        return RunResult(output: "", outcome: .rejected(diagnostics))
    case .compiled(let compiled):
        return execute(compiled, limits: limits, stepQuantum: stepQuantum)
    }
}

public func execute(_ compiled: CompiledProgram, limits: ResourceLimits = ResourceLimits(), stepQuantum: Int = .max) -> RunResult {
    let machine = Machine(program: compiled.program, limits: limits)
    while true {
        switch machine.run(stepQuantum: stepQuantum) {
        case .paused:
            continue
        case .completed:
            return RunResult(output: machine.takeOutput(), outcome: .completed)
        case .trapped(let trap):
            let position = compiled.map.position(atUTF8Offset: trap.position)
            return RunResult(
                output: machine.takeOutput(),
                outcome: .trapped(RuntimeTrap(reason: trap.reason.message, line: position.line))
            )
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
private let sliceSteps = 10_000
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

public final class ProgramSession {
    private let machine: Machine
    private let map: SourceMap
    private let eventSteps: Int
    private let stepQuantum: Int
    public private(set) var outcome: ViewOutcome = .noRootView
    private var isHandling = false
    private var isClosed = false
    private var sliceStart = ContinuousClock.now
    private let idleAfterBatch = MainThreadIdle()

    public init(
        _ compiled: CompiledProgram,
        limits: ResourceLimits = ResourceLimits(),
        stepQuantum: Int = .max,
        eventSteps: Int = defaultEventSteps
    ) {
        machine = Machine(program: compiled.program, limits: limits)
        map = compiled.map
        self.eventSteps = eventSteps
        self.stepQuantum = stepQuantum
        if let trap = runToEnd() ?? setUpRootView() {
            outcome = .trapped(trap)
        } else {
            evaluate()
        }
    }

    private func setUpRootView() -> RuntimeTrap? {
        guard let function = machine.rootSetupFunction else { return nil }
        machine.beginCall(function: function)
        return runToEnd()
    }

    private func runToEnd() -> RuntimeTrap? {
        while true {
            switch machine.run(stepQuantum: stepQuantum) {
            case .paused:
                continue
            case .completed:
                return nil
            case .trapped(let trap):
                return runtimeTrap(trap)
            }
        }
    }

    private func runtimeTrap(_ trap: MachineTrap) -> RuntimeTrap {
        let position = map.position(atUTF8Offset: trap.position)
        return RuntimeTrap(reason: trap.reason.message, line: position.line)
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
    private func runInSlices(_ slice: Duration) async -> RuntimeTrap? {
        while true {
            switch machine.run(stepQuantum: min(stepQuantum, sliceSteps)) {
            case .paused:
                await restIfDue(slice)
                if isClosed { return closedTrap }
            case .completed:
                return nil
            case .trapped(let trap):
                return runtimeTrap(trap)
            }
        }
    }

    @MainActor
    public func handle(_ events: [ProgramEvent], slice: Duration = defaultSlice) async -> ViewOutcome {
        guard case .rendered = outcome, !isHandling, !isClosed else { return outcome }
        isHandling = true
        restartSliceAfterIdleTime()
        defer { finishHandling() }
        var changed = false
        _ = machine.takeTransaction()
        if !events.contains(where: \.isUnattended) {
            machine.releaseRemovedActions()
        }
        for event in events {
            switch event {
            case .action(let index), .unattendedAction(let index):
                guard machine.beginAction(index, allowingSteps: eventSteps, afterRemoval: event != .action(index)) else { continue }
                changed = true
                if let trap = await runInSlices(slice) {
                    outcome = .trapped(trap)
                    return outcome
                }
            case .actionGroup(let indexes):
                guard indexes.allSatisfy(machine.hasAction) else { continue }
                for index in indexes where machine.beginAction(index, allowingSteps: eventSteps) {
                    changed = true
                    if let trap = await runInSlices(slice) {
                        outcome = .trapped(trap)
                        return outcome
                    }
                }
            case .write(let index, let value):
                switch machine.writeBinding(index, value) {
                case .ignored:
                    continue
                case .exceededMemory:
                    outcome = .trapped(RuntimeTrap(reason: TrapReason.memoryLimitExceeded.message, line: 0))
                    return outcome
                case .trapped(let trap):
                    outcome = .trapped(runtimeTrap(trap))
                    return outcome
                case .written:
                    changed = true
                }
            }
            await restIfDue(slice)
            if isClosed {
                outcome = .trapped(closedTrap)
                return outcome
            }
        }
        guard changed, let function = machine.rootViewFunction else { return outcome }
        machine.allowSteps(eventSteps)
        machine.beginCall(function: function)
        finishEvaluation(await runInSlices(slice))
        return outcome
    }

    public func takeTransaction() -> BatchTransaction {
        machine.takeTransaction()
    }

    @MainActor
    private func finishHandling() {
        idleAfterBatch.awaitNext()
        isHandling = false
        if isClosed {
            machine.releaseAllValues()
        }
    }

    private func evaluate() {
        guard let function = machine.rootViewFunction else {
            outcome = .noRootView
            return
        }
        machine.beginCall(function: function)
        finishEvaluation(runToEnd())
    }

    private func finishEvaluation(_ trap: RuntimeTrap?) {
        if let trap {
            outcome = .trapped(trap)
        } else if let view = machine.takeViewResult(), machine.viewTreeProblem == nil {
            outcome = .rendered(view)
        } else if let problem = machine.viewTreeProblem {
            outcome = .trapped(RuntimeTrap(reason: problem.message, line: 0))
        } else {
            outcome = .noRootView
        }
    }

    @discardableResult
    public func perform(action index: Int) -> ViewOutcome {
        guard case .rendered = outcome, !isHandling, !isClosed, machine.beginAction(index, allowingSteps: eventSteps) else { return outcome }
        if let trap = runToEnd() {
            outcome = .trapped(trap)
        } else {
            machine.allowSteps(eventSteps)
            evaluate()
        }
        return outcome
    }

    @discardableResult
    public func write(binding index: Int, _ value: ViewArgument) -> ViewOutcome {
        guard case .rendered = outcome, !isHandling, !isClosed else { return outcome }
        switch machine.writeBinding(index, value) {
        case .ignored:
            return outcome
        case .exceededMemory:
            outcome = .trapped(RuntimeTrap(reason: TrapReason.memoryLimitExceeded.message, line: 0))
        case .trapped(let trap):
            outcome = .trapped(runtimeTrap(trap))
        case .written:
            machine.allowSteps(eventSteps)
            evaluate()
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
        if !isHandling {
            machine.releaseAllValues()
        }
        let statistics = machine.heapStatistics
        return LeakReport(liveObjects: statistics.liveObjects, liveBytes: statistics.liveBytes)
    }
}

public func evaluateRootView(
    _ compiled: CompiledProgram,
    limits: ResourceLimits = ResourceLimits(),
    stepQuantum: Int = .max
) -> ViewResult {
    let session = ProgramSession(compiled, limits: limits, stepQuantum: stepQuantum)
    let output = session.takeOutput()
    let outcome = session.outcome
    return ViewResult(output: output, outcome: outcome, leftover: session.close())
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
    let machine = Machine(program: compiled.program)
    _ = machine.run()
    machine.releaseAllValues()
    let statistics = machine.heapStatistics
    return LeakReport(liveObjects: statistics.liveObjects, liveBytes: statistics.liveBytes)
}
