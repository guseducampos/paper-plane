import EngineBytecode
import EngineCompile
import Foundation
import EngineParse
import EngineResolve
import EngineVM

@_exported import struct EngineDiagnostics.Diagnostic
@_exported import enum EngineDiagnostics.DiagnosticCode
@_exported import struct EngineDiagnostics.SourceMap
@_exported import struct EngineVM.ResourceLimits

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
}

public enum CompileResult: Sendable {
    case compiled(CompiledProgram)
    case rejected([Diagnostic])
}

private let compilationStackBytes = 1 << 28

private final class CompilationResultBox: @unchecked Sendable {
    var result: CompileResult?
}

public func compileProgram(source: String) -> CompileResult {
    let box = CompilationResultBox()
    let finished = DispatchSemaphore(value: 0)
    let thread = Thread {
        box.result = compileOnCurrentThread(source: source)
        finished.signal()
    }
    thread.stackSize = compilationStackBytes
    thread.start()
    finished.wait()
    return box.result ?? .rejected([])
}

private func compileOnCurrentThread(source: String) -> CompileResult {
    let parsed = parse(source: source)
    guard parsed.diagnostics.isEmpty else { return .rejected(parsed.diagnostics) }
    let resolution = resolve(parsed)
    guard let resolved = resolution.program else { return .rejected(resolution.diagnostics) }
    let compilation = compile(resolved, map: parsed.map)
    guard let program = compilation.program else { return .rejected(compilation.diagnostics) }
    return .compiled(CompiledProgram(program: program, map: parsed.map))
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
