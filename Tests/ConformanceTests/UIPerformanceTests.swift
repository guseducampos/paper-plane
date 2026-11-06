import Engine
import EngineHarness
import Foundation
import Testing
import ViewSnapshot

struct UIBudget: Sendable, CustomTestStringConvertible {
    let file: String
    let steps: [InteractionStep]
    let frameRatio: Double
    let stepRatio: Double
    let stall: Duration

    var testDescription: String { file }

    var url: URL {
        ConformanceLayout.repositoryRoot.appending(path: "Benchmarks/\(file)")
    }

    func allows(_ engine: Duration, against native: Duration, ratio: Double) -> Bool {
        engine <= native * ratio + uiSlack
    }
}

struct UIMeasurement: Sendable, CustomStringConvertible {
    var firstFrame: Duration
    var steps: [Duration]
    var longestStall: Duration

    var description: String {
        let steps = steps.map { "\(milliseconds($0))" }.joined(separator: ", ")
        return "first frame \(milliseconds(firstFrame)) ms, steps [\(steps)] ms, longest stall \(milliseconds(longestStall)) ms"
    }

    func fastest(with other: UIMeasurement) -> UIMeasurement {
        UIMeasurement(
            firstFrame: min(firstFrame, other.firstFrame),
            steps: zip(steps, other.steps).map { min($0, $1) },
            longestStall: min(longestStall, other.longestStall)
        )
    }
}

private func milliseconds(_ duration: Duration) -> Int {
    Int((duration / .milliseconds(1)).rounded())
}

private let uiSlack = Duration.milliseconds(20)
private let uiAttempts = 3

let uiBudgets = [
    UIBudget(
        file: "ui-rows.swift",
        steps: [.press(0), .type(0, text: "hello"), .toggle(1, to: true)],
        frameRatio: 3,
        stepRatio: 10,
        stall: .milliseconds(400)
    ),
    UIBudget(
        file: "view-tree.swift",
        steps: [.press(0), .press(0)],
        frameRatio: 3,
        stepRatio: 30,
        stall: .milliseconds(1500)
    ),
    UIBudget(
        file: "ui-long-action.swift",
        steps: [.press(0), .press(0)],
        frameRatio: 10,
        stepRatio: 80,
        stall: .milliseconds(100)
    ),
]

func violations(of budget: UIBudget, engine: UIMeasurement, native: UIMeasurement) -> [String] {
    var found: [String] = []
    if !budget.allows(engine.firstFrame, against: native.firstFrame, ratio: budget.frameRatio) {
        found.append("first frame is over \(budget.frameRatio)x native")
    }
    for (index, (engineStep, nativeStep)) in zip(engine.steps, native.steps).enumerated()
    where !budget.allows(engineStep, against: nativeStep, ratio: budget.stepRatio) {
        found.append("step \(index) is over \(budget.stepRatio)x native")
    }
    if engine.longestStall > budget.stall {
        found.append("the main thread stalled over \(milliseconds(budget.stall)) ms")
    }
    return found
}

@MainActor
private func measureEngine(_ compiled: CompiledProgram, steps: [InteractionStep]) async -> UIMeasurement? {
    guard let live = LiveProgram(compiled) else {
        Issue.record("engine did not produce a view")
        return nil
    }
    defer { _ = live.finish() }
    var measurement = UIMeasurement(firstFrame: live.firstFrame, steps: [], longestStall: .zero)
    for step in steps {
        let before = live.model.node
        guard let timing = await live.measure(step) else {
            Issue.record("engine step \(step) found no control or did not finish")
            return nil
        }
        #expect(live.model.node != before, "engine step \(step) changed nothing")
        measurement.steps.append(timing.total)
        measurement.longestStall = max(measurement.longestStall, timing.longestStall)
    }
    return measurement
}

private func measureNative(_ binary: URL, stepCount: Int) async throws -> UIMeasurement? {
    let output = try await ProcessRunner.run(executable: binary, arguments: [], timeout: 120)
    guard output.exit == .exited(0) else {
        Issue.record("swiftc build ended with \(output.exit)")
        return nil
    }
    var measurement = UIMeasurement(firstFrame: .zero, steps: [], longestStall: .zero)
    for line in String(decoding: output.stdout, as: UTF8.self).split(separator: "\n") {
        let fields = line.split(separator: " ")
        let values = fields.dropFirst().compactMap { Double($0) }.map { Duration.microseconds(Int64($0 * 1000)) }
        switch (fields.first, values.count) {
        case ("first", 1): measurement.firstFrame = values[0]
        case ("step", 2):
            measurement.steps.append(values[0])
            measurement.longestStall = max(measurement.longestStall, values[1])
        default:
            Issue.record("unexpected swiftc timing line: \(line)")
            return nil
        }
    }
    guard measurement.steps.count == stepCount else {
        Issue.record("swiftc build timed \(measurement.steps.count) of \(stepCount) steps")
        return nil
    }
    return measurement
}

@MainActor
func checkUIBudget(_ budget: UIBudget) async throws {
    let source = try String(contentsOf: budget.url, encoding: .utf8)
    guard case .compiled(let compiled) = compileProgram(source: source) else {
        Issue.record("engine rejected \(budget.file)")
        return
    }
    let binary = try await NativeCompiler.compiledTimed(source: source, steps: budget.steps)
    var bestEngine: UIMeasurement?
    var bestNative: UIMeasurement?
    for _ in 0..<uiAttempts {
        guard let native = try await measureNative(binary, stepCount: budget.steps.count),
              let engine = await measureEngine(compiled, steps: budget.steps) else { return }
        bestNative = bestNative.map { $0.fastest(with: native) } ?? native
        bestEngine = bestEngine.map { $0.fastest(with: engine) } ?? engine
        if let bestEngine, let bestNative, violations(of: budget, engine: bestEngine, native: bestNative).isEmpty {
            return
        }
    }
    guard let bestEngine, let bestNative else { return }
    let found = violations(of: budget, engine: bestEngine, native: bestNative).joined(separator: "; ")
    Issue.record("\(budget.file): \(found). Engine: \(bestEngine). swiftc: \(bestNative).")
}
