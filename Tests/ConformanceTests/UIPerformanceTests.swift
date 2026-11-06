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

private final class TestBundleMarker {}

private let duiExecutable = Bundle(for: TestBundleMarker.self).bundleURL
    .deletingLastPathComponent()
    .appending(path: "dui")

private func stepsJSON(_ steps: [InteractionStep]) -> String {
    "[" + steps.map { step in
        switch step {
        case .press(let index): "\(index)"
        case .toggle(let index, let value): "{\"toggle\": \(index), \"to\": \(value)}"
        case .type(let index, let text): "{\"type\": \(index), \"text\": \(text.debugDescription)}"
        }
    }.joined(separator: ", ") + "]"
}

func parseTimings(_ output: String, stepCount: Int) -> UIMeasurement? {
    var firstFrame: Duration?
    var measurement = UIMeasurement(firstFrame: .zero, steps: [], longestStall: .zero)
    for line in output.split(separator: "\n") {
        let fields = line.split(separator: " ")
        let values = fields.dropFirst().compactMap { Double($0) }.filter { $0.isFinite && $0 >= 0 && $0 < 1e9 }
        guard values.count == fields.count - 1 else { return nil }
        let durations = values.map { Duration.microseconds(Int64($0 * 1000)) }
        switch (fields.first, durations.count) {
        case ("first", 1) where firstFrame == nil:
            firstFrame = durations[0]
        case ("step", 2) where firstFrame != nil:
            measurement.steps.append(durations[0])
            measurement.longestStall = max(measurement.longestStall, durations[1])
        default:
            return nil
        }
    }
    guard let firstFrame, measurement.steps.count == stepCount else { return nil }
    measurement.firstFrame = firstFrame
    return measurement
}

private func measure(_ executable: URL, arguments: [String], stepCount: Int, side: String) async throws -> UIMeasurement? {
    let output = try await ProcessRunner.run(executable: executable, arguments: arguments, timeout: 120)
    guard output.exit == .exited(0) else {
        Issue.record("\(side) ended with \(output.exit): \(output.stderrText)")
        return nil
    }
    let text = String(decoding: output.stdout, as: UTF8.self)
    guard let measurement = parseTimings(text, stepCount: stepCount) else {
        Issue.record("\(side) printed unexpected timings: \(text)")
        return nil
    }
    return measurement
}

func checkUIBudget(_ budget: UIBudget) async throws {
    let source = try String(contentsOf: budget.url, encoding: .utf8)
    let binary = try await NativeCompiler.compiledTimed(source: source, steps: budget.steps)
    let engineArguments = ["time", budget.url.path, stepsJSON(budget.steps)]
    var bestEngine: UIMeasurement?
    var bestNative: UIMeasurement?
    for _ in 0..<uiAttempts {
        guard let native = try await measure(binary, arguments: [], stepCount: budget.steps.count, side: "swiftc build"),
              let engine = try await measure(duiExecutable, arguments: engineArguments, stepCount: budget.steps.count, side: "dui time")
        else { return }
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

@Test("Timing output is read strictly", arguments: [
    "first 1\nstep 1 x 2",
    "first 1\nstep nan 1",
    "first 1e300\nstep 1 1",
    "step 1 1\nfirst 1",
    "first 1\nfirst 1\nstep 1 1",
    "first 1\nstep 1 1\nstep 1 1",
    "first 1\nstep -1 1",
])
func timingOutputIsReadStrictly(output: String) {
    #expect(parseTimings(output, stepCount: 1) == nil)
}

@Test("Timing output is read")
func timingOutputIsRead() throws {
    let measurement = try #require(parseTimings("first 2.5\nstep 10 4\nstep 20 3", stepCount: 2))
    #expect(measurement.firstFrame == .microseconds(2500))
    #expect(measurement.steps == [.milliseconds(10), .milliseconds(20)])
    #expect(measurement.longestStall == .milliseconds(4))
}
