import Combine
import Engine
import EngineBytecode
import EngineHarness
import EngineSwiftUI
import Foundation
import OSLog
import SwiftUI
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

let dashboardSteps: [InteractionStep] = [.press(0), .press(1), .press(0), .toggle(0, to: false), .type(1, text: "co")]
let settingsSteps: [InteractionStep] = [.type(0, text: "Ada"), .press(0), .toggle(2, to: true), .press(1)]

let uiBudgets = [
    UIBudget(
        file: "ui-rows.swift",
        steps: [.press(0), .type(0, text: "hello"), .toggle(1, to: true)],
        frameRatio: 3,
        stepRatio: 5,
        stall: .milliseconds(400)
    ),
    UIBudget(
        file: "view-tree.swift",
        steps: [.press(0), .press(0)],
        frameRatio: 3,
        stepRatio: 6,
        stall: .milliseconds(600)
    ),
    UIBudget(
        file: "ui-dashboard.swift",
        steps: dashboardSteps,
        frameRatio: 3,
        stepRatio: 6,
        stall: .milliseconds(150)
    ),
    UIBudget(
        file: "ui-settings-form.swift",
        steps: settingsSteps,
        frameRatio: 3,
        stepRatio: 6,
        stall: .milliseconds(150)
    ),
    UIBudget(
        file: "ui-animated-toggle.swift",
        steps: [.press(0), .press(0), .press(0)],
        frameRatio: 3,
        stepRatio: 6,
        stall: .milliseconds(150)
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

let paperplaneExecutable = Bundle(for: TestBundleMarker.self).bundleURL
    .deletingLastPathComponent()
    .appending(path: "paperplane")

private func jsonString(_ text: String) -> String {
    (try? JSONEncoder().encode(text)).map { String(decoding: $0, as: UTF8.self) } ?? "\"\""
}

func stepsJSON(_ steps: [InteractionStep]) -> String {
    "[" + steps.map { step in
        switch step {
        case .press(let index): "\(index)"
        case .toggle(let index, let value): "{\"toggle\": \(index), \"to\": \(value)}"
        case .type(let index, let text): "{\"type\": \(index), \"text\": \(jsonString(text))}"
        case .doubleClick(let index): "{\"doubleClick\": \(index)}"
        case .hold(let index, let seconds): "{\"hold\": \(index), \"seconds\": \(seconds)}"
        case .submit(let index): "{\"submit\": \(index)}"
        case .scroll(let offset): "{\"scroll\": \(offset)}"
        case .rowAction(let row): "{\"rowAction\": \(row)}"
        }
    }.joined(separator: ", ") + "]"
}

private let engineStatisticsLines: Set<Substring> = ["renders", "lazy"]

func parseTimings(_ output: String, stepCount: Int) -> UIMeasurement? {
    var firstFrame: Duration?
    var measurement = UIMeasurement(firstFrame: .zero, steps: [], longestStall: .zero)
    for line in output.split(separator: "\n") {
        let fields = line.split(separator: " ")
        guard !engineStatisticsLines.contains(fields.first ?? "") else { continue }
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
    let text = String(decoding: withoutFrameworkLogs(output.stdout), as: UTF8.self)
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
              let engine = try await measure(paperplaneExecutable, arguments: engineArguments, stepCount: budget.steps.count, side: "paperplane time")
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

private func measurement(_ first: Int, _ steps: [Int], _ stall: Int) -> UIMeasurement {
    UIMeasurement(firstFrame: .milliseconds(first), steps: steps.map { .milliseconds($0) }, longestStall: .milliseconds(stall))
}

@Test("Budgets allow the native time times the ratio plus slack, and cap the stall")
func budgetsAllowRatioPlusSlack() {
    let budget = UIBudget(file: "x.swift", steps: [.press(0)], frameRatio: 2, stepRatio: 3, stall: .milliseconds(50))
    let native = measurement(10, [10], 5)
    #expect(violations(of: budget, engine: measurement(40, [50], 50), native: native).isEmpty)
    #expect(violations(of: budget, engine: measurement(41, [50], 50), native: native).count == 1)
    #expect(violations(of: budget, engine: measurement(40, [51], 50), native: native).count == 1)
    #expect(violations(of: budget, engine: measurement(40, [50], 51), native: native).count == 1)
    #expect(measurement(5, [9, 1], 7).fastest(with: measurement(6, [2, 3], 4)).description == measurement(5, [2, 1], 4).description)
}

let missingControlSteps = ["[-1]", "[99]", "[{\"toggle\": -1, \"to\": true}]", "[{\"type\": 5, \"text\": \"a\"}]"]

func checkDuiTimeFails(source: String, steps: String, message: String) async throws {
    let directory = FileManager.default.temporaryDirectory.appending(path: "paperplane-\(UUID().uuidString)")
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: directory) }
    let program = directory.appending(path: "program.swift")
    try source.write(to: program, atomically: true, encoding: .utf8)
    let output = try await ProcessRunner.run(executable: paperplaneExecutable, arguments: ["time", program.path, steps], timeout: 120)
    #expect(output.exit == .exited(1), "\(output.stderrText)")
    #expect(output.stderrText.contains(message), "\(output.stderrText)")
}

func checkDuiRenderLive(source: String, expectsNote: Bool) async throws {
    let directory = FileManager.default.temporaryDirectory.appending(path: "paperplane-\(UUID().uuidString)")
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: directory) }
    let program = directory.appending(path: "program.swift")
    let image = directory.appending(path: "program.png")
    try source.write(to: program, atomically: true, encoding: .utf8)
    let start = ContinuousClock.now
    let output = try await ProcessRunner.run(executable: paperplaneExecutable, arguments: ["render", program.path, image.path, "--live"], timeout: 120)
    #expect(output.exit == .exited(0), "\(output.stderrText)")
    #expect(ContinuousClock.now - start < .seconds(20))
    #expect(FileManager.default.fileExists(atPath: image.path))
    #expect(output.stderrText.contains("still had tasks running") == expectsNote, "\(output.stderrText)")
}

let tickingProgram = """
import SwiftUI

struct ContentView: View {
    @State private var tick = 0

    var body: some View {
        Text("Tick \\(tick)")
            .task {
                while true {
                    tick += 1
                    try? await Task.sleep(for: .seconds(1))
                }
            }
    }
}
"""

let finishingTaskProgram = """
import SwiftUI

struct ContentView: View {
    @State private var loaded = false

    var body: some View {
        Text(loaded ? "Loaded" : "Loading")
            .task { loaded = true }
    }
}
"""

let buttonThatChangesNothing = """
import SwiftUI

struct ContentView: View {
    var body: some View {
        Button("Nothing") {}
    }
}
"""

@Test("Step JSON escapes control characters")
func stepJSONEscapesControlCharacters() throws {
    let json = stepsJSON([.type(0, text: "a\u{7F}\n\"")])
    let decoded = try JSONDecoder().decode([InteractionStep].self, from: Data(json.utf8))
    #expect(decoded == [.type(0, text: "a\u{7F}\n\"")])
}

private func text(_ value: String) -> ViewNode {
    ViewNode(api: 1, arguments: [.string(value)])
}

private func row(_ id: ViewArgument, _ content: [ViewNode]) -> ViewNode {
    ViewNode(api: forEachElementAPI, arguments: [id, .views(content)])
}

private func list(_ rows: [ViewNode]) -> ViewNode {
    ViewNode(api: forEachViewAPI, arguments: [.views(rows)])
}

private func stack(_ children: [ViewNode]) -> ViewNode {
    ViewNode(api: 2, arguments: [.int(0), .views(children)])
}

private func storage(_ node: ViewNode) -> UnsafeRawPointer? {
    node.arguments.withUnsafeBufferPointer { $0.baseAddress.map(UnsafeRawPointer.init) }
}

let sharingCases: [(String, ViewNode, ViewNode)] = [
    ("same tree", stack([text("a"), text("b")]), stack([text("a"), text("b")])),
    ("changed leaf", stack([text("a"), text("b")]), stack([text("a"), text("c")])),
    ("added child", stack([text("a")]), stack([text("a"), text("b")])),
    ("removed child", stack([text("a"), text("b")]), stack([text("b")])),
    ("different api", stack([text("a")]), text("a")),
    ("row inserted first", list([row(.int(1), [text("a")]), row(.int(2), [text("b")])]),
     list([row(.int(0), [text("z")]), row(.int(1), [text("a")]), row(.int(2), [text("b")])])),
    ("rows swapped", list([row(.int(1), [text("a")]), row(.int(2), [text("b")])]),
     list([row(.int(2), [text("b")]), row(.int(1), [text("a")])])),
    ("duplicate ids", list([row(.string("x"), [text("a")]), row(.string("x"), [text("b")])]),
     list([row(.string("x"), [text("b")]), row(.string("x"), [text("b")])])),
    ("row content changed", list([row(.int(1), [text("a")])]), list([row(.int(1), [text("b")])])),
    ("row inserted and a later row changed", list([row(.int(1), [text("a")]), row(.int(2), [text("b")])]),
     list([row(.int(0), [text("z")]), row(.int(1), [text("a")]), row(.int(2), [text("c")])])),
    ("rows without ids", list([row(.double(1), [text("a")]), row(.double(2), [text("b")])]),
     list([row(.double(2), [text("b")]), row(.double(1), [text("a")])])),
    ("one child becomes a list", ViewNode(api: 3, arguments: [.view(text("a"))]),
     ViewNode(api: 3, arguments: [.views([text("a")])])),
    ("missing argument", ViewNode(api: 3, arguments: [nil, .view(text("a"))]),
     ViewNode(api: 3, arguments: [.int(1), .view(text("a"))])),
]

@Test("Sharing unchanged parts keeps the new tree's value", arguments: sharingCases.indices)
func sharingKeepsTheNewValue(index: Int) {
    let (_, old, new) = sharingCases[index]
    let (shared, isUnchanged) = new.sharingUnchangedParts(of: old)
    #expect(shared == new)
    #expect(isUnchanged == (new == old))
}

@Test("An unchanged subtree reuses the old storage")
func anUnchangedSubtreeReusesTheOldStorage() throws {
    let kept = stack([text("a"), text("b")])
    let old = stack([kept, text("old")])
    let new = stack([stack([text("a"), text("b")]), text("new")])
    let (shared, isUnchanged) = new.sharingUnchangedParts(of: old)
    #expect(!isUnchanged)
    guard case .views(let children)? = shared.arguments[1] else {
        Issue.record("expected children")
        return
    }
    guard case .views(let oldChildren)? = old.arguments[1] else {
        Issue.record("expected old children")
        return
    }
    #expect(storage(children[0]) == storage(kept))
    #expect(storage(children[1]) != storage(oldChildren[1]))
    #expect(storage(shared) != storage(old))
    let rows = list([row(.int(1), [text("a")]), row(.int(2), [text("b")])])
    let inserted = list([row(.int(0), [text("z")]), row(.int(1), [text("a")]), row(.int(2), [text("b")])])
    guard case .views(let oldRows)? = rows.arguments[0],
          case .views(let newRows)? = inserted.sharingUnchangedParts(of: rows).node.arguments[0] else {
        Issue.record("expected rows")
        return
    }
    #expect(storage(newRows[1]) == storage(oldRows[0]))
    #expect(storage(newRows[2]) == storage(oldRows[1]))
}

@MainActor
@Test("An event that changes nothing does not notify the view")
func anEventThatChangesNothingDoesNotNotify() async throws {
    let source = """
    import SwiftUI

    struct ContentView: View {
        var body: some View {
            Button("Nothing") {}
        }
    }
    """
    guard case .compiled(let compiled) = compileProgram(source: source) else {
        Issue.record("engine rejected the program")
        return
    }
    let session = ProgramSession(compiled)
    guard case .rendered(let first) = session.outcome, let action = EngineControls.actionID(at: 0, in: first) else {
        Issue.record("engine did not produce a view")
        return
    }
    let model = ProgramModel(node: first) { events in
        if case .rendered(let view) = await session.handle(events) { return view }
        return nil
    }
    var notifications = 0
    let subscription = model.objectWillChange.sink { notifications += 1 }
    model.perform(action)
    let deadline = ContinuousClock.now + mainActorWaitLimit
    while !model.isIdle, ContinuousClock.now < deadline {
        try await Task.sleep(for: .milliseconds(5))
    }
    subscription.cancel()
    #expect(model.isIdle)
    #expect(notifications == 0)
    #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
}

@MainActor
private func liveModel(for source: String) -> (ProgramSession, ProgramModel, action: Int)? {
    guard case .compiled(let compiled) = compileProgram(source: source) else { return nil }
    let session = ProgramSession(compiled)
    guard case .rendered(let first) = session.outcome, let action = EngineControls.actionID(at: 0, in: first) else {
        _ = session.close()
        return nil
    }
    let model = ProgramModel(node: first) { events in
        if case .rendered(let view) = await session.handle(events) { return view }
        return nil
    }
    return (session, model, action)
}

private let counterProgram = """
import SwiftUI

struct ContentView: View {
    @State private var count = 0

    var body: some View {
        Button("Count \\(count)") { count += 1 }
    }
}
"""

@MainActor
@Test("A quick action that arrives after an idle wait has drawn its tree when perform returns")
func aQuickActionFinishesInsideItsEvent() async throws {
    let (session, model, action) = try #require(liveModel(for: counterProgram))
    try await Task.sleep(for: defaultSlice * 3)
    let before = model.node
    model.perform(action)
    #expect(model.isIdle)
    #expect(model.node != before)
    var finishedAfterARealIdleWait = false
    for _ in 0..<50 where !finishedAfterARealIdleWait {
        try await Task.sleep(for: defaultSlice * 3)
        let previous = model.node
        model.perform(action)
        finishedAfterARealIdleWait = model.isIdle && model.node != previous
        while !model.isIdle {
            try await Task.sleep(for: .milliseconds(1))
        }
    }
    #expect(finishedAfterARealIdleWait)
    #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
}

@MainActor
@Test("A long action still returns to the run loop within a slice")
func aLongActionStillReturnsWithinASlice() async throws {
    let source = try String(contentsOf: ConformanceLayout.repositoryRoot.appending(path: "Benchmarks/ui-long-action.swift"), encoding: .utf8)
    let (session, model, action) = try #require(liveModel(for: source))
    let start = ContinuousClock.now
    model.perform(action)
    let returned = start.duration(to: .now)
    #expect(!model.isIdle)
    #expect(returned < .milliseconds(100))
    try await waitForIdle(model)
    #expect(model.isIdle)
    #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
}

let clearedFieldProgram = """
import SwiftUI

struct ContentView: View {
    @State private var name = ""

    var body: some View {
        VStack {
            TextField("Name", text: $name)
            Button("Clear") { name = "" }
        }
        .frame(width: 200)
    }
}
"""

let viewUpdateIssueSubsystem = "com.apple.runtime-issues"

func viewUpdateIssueDates(since start: Date) -> [Date]? {
    guard let store = try? OSLogStore(scope: .currentProcessIdentifier),
          let entries = try? store.getEntries(at: store.position(date: start)) else { return nil }
    return entries.compactMap { $0 as? OSLogEntryLog }
        .filter { $0.subsystem == viewUpdateIssueSubsystem && $0.composedMessage.contains("view update") && $0.date >= start }
        .map(\.date)
}

@MainActor
final class PublishingDuringItsBody: ObservableObject {
    @Published var count = 0
}

struct ViewPublishingDuringItsBody: View {
    @ObservedObject var model: PublishingDuringItsBody

    var body: some View {
        if model.count == 0 {
            let _ = model.count += 1
        }
        return Text(verbatim: "count \(model.count)")
    }
}

@MainActor
private func issuesLoggedByAToggleClickAndTyping() async throws -> [Date] {
    guard case .compiled(let toggled) = compileProgram(source: toggledTextProgram), let toggle = LiveProgram(toggled),
          case .compiled(let typed) = compileProgram(source: clearedFieldProgram), let field = LiveProgram(typed),
          case .compiled(let refusing) = compileProgram(source: refusingFieldProgram), let computed = LiveProgram(refusing) else {
        Issue.record("engine did not produce a view")
        return []
    }
    let start = Date()
    #expect(toggle.perform(.toggle(0, to: true)))
    #expect(await toggle.waitUntilIdle(limit: mainActorWaitLimit))
    #expect(field.perform(.type(0, text: "abc")))
    #expect(await field.waitUntilIdle(limit: mainActorWaitLimit))
    #expect(field.model.node.flatMap { $0.boundValue(EngineControls.binding(at: 0, in: $0)?.id ?? -1) } == .string("abc"))
    #expect(computed.perform(.type(0, text: "abc")))
    #expect(await computed.waitUntilIdle(limit: mainActorWaitLimit))
    _ = await toggle.finish()
    _ = await field.finish()
    _ = await computed.finish()
    try await Task.sleep(for: .milliseconds(50))
    let boundary = Date()
    let misbehaving = LiveSnapshot(ViewPublishingDuringItsBody(model: PublishingDuringItsBody()))
    misbehaving.finish()
    try await Task.sleep(for: .milliseconds(300))
    let issues = try #require(viewUpdateIssueDates(since: start), "the process log could not be read")
    #expect(!issues.isEmpty, "the log did not record the view that publishes during its body, so this check sees nothing")
    return issues.filter { $0 < boundary }
}

let viewUpdateIssueAttempts = 3

@MainActor
func checkWritesPublishOutsideViewUpdates() async throws {
    var issues: [Date] = []
    for _ in 0..<viewUpdateIssueAttempts {
        issues = try await issuesLoggedByAToggleClickAndTyping()
        if issues.isEmpty { return }
    }
    Issue.record("a toggle click or a typed character was published while SwiftUI updated its views in each of \(viewUpdateIssueAttempts) attempts: \(issues)")
}

let refusingFieldProgram = """
import SwiftUI

struct ContentView: View {
    @State private var name = ""

    var body: some View {
        TextField("Name", text: Binding(get: { name }, set: { _ in name = "" }))
            .frame(width: 200)
    }
}
"""

@MainActor
func checkFieldClearedInTheSameBatch() async throws {
    guard case .compiled(let compiled) = compileProgram(source: refusingFieldProgram),
          let live = LiveProgram(compiled), let reference = LiveProgram(compiled) else {
        Issue.record("engine did not produce a view")
        return
    }
    let expected = reference.image()
    _ = await reference.finish()
    #expect(live.perform(.type(0, text: "abc")))
    #expect(await live.waitUntilIdle(limit: mainActorWaitLimit))
    #expect(live.model.pendingValue(EngineControls.binding(at: 0, in: first(live))?.id ?? -1) == nil)
    #expect(live.model.epoch >= 1, "no typed character was reset in the batch that wrote it")
    #expect(live.image() == expected, "the field still shows the typed text")
    #expect(await live.finish() == LeakReport(liveObjects: 0, liveBytes: 0))
}

@MainActor
func checkAToggleClickRunsInsideTheClickAndRendersInThePass(source: String) async throws {
    guard case .compiled(let compiled) = compileProgram(source: source), let live = LiveProgram(compiled) else {
        Issue.record("engine did not produce a view")
        return
    }
    let before = live.model.node
    let inAPass = live.model.updatesRenderedInAPass
    let outsideAPass = live.model.updatesRenderedOutsideAPass
    #expect(live.performTimed(.toggle(0, to: true)) != nil)
    #expect(live.model.isIdle, "the toggle's write was still waiting when the click returned")
    #expect(!live.model.isSettled, "the write's batch opened no update for SwiftUI's pass to render")
    #expect(await live.waitUntilIdle(limit: mainActorWaitLimit))
    #expect(live.model.node != before)
    #expect(live.model.updatesRenderedInAPass == inAPass + 1, "the write's update was not rendered in SwiftUI's pass")
    #expect(live.model.updatesRenderedOutsideAPass == outsideAPass)
    #expect(await live.finish() == LeakReport(liveObjects: 0, liveBytes: 0))
}

let toggledTextProgram = """
import SwiftUI

struct ContentView: View {
    @State private var isOn = false

    var body: some View {
        VStack {
            Toggle("Done", isOn: $isOn)
            Text(isOn ? "Done" : "Open")
        }
        .frame(width: 200)
    }
}
"""

let toggledThroughAComputedBindingProgram = """
import SwiftUI

struct ContentView: View {
    @State private var isOn = false

    var body: some View {
        VStack {
            Toggle("Done", isOn: Binding(get: { isOn }, set: { isOn = $0 }))
            Text(isOn ? "Done" : "Open")
        }
        .frame(width: 200)
    }
}
"""

@MainActor
func checkAWriteAndAnActionOfOneEventAreOneUpdate() async throws {
    guard case .compiled(let compiled) = compileProgram(source: typedAndAddedProgram), let live = LiveProgram(compiled),
          let field = EngineControls.binding(at: 0, in: first(live))?.id,
          let add = EngineControls.actionID(at: 0, in: first(live)) else {
        Issue.record("engine did not produce a view")
        return
    }
    let inAPass = live.model.updatesRenderedInAPass
    let outsideAPass = live.model.updatesRenderedOutsideAPass
    live.model.write(field, .string("a"))
    live.model.perform(add)
    #expect(await live.waitUntilIdle(limit: mainActorWaitLimit))
    #expect(live.session.takeOutput() == "name '' to 'ab'\n")
    let theActionsUpdateAndTheChangeCallbacks = 2
    #expect(live.model.updatesRenderedOutsideAPass == outsideAPass + theActionsUpdateAndTheChangeCallbacks, "the write's update was rendered apart from the action's")
    #expect(live.model.updatesRenderedInAPass == inAPass)
    #expect(await live.finish() == LeakReport(liveObjects: 0, liveBytes: 0))
}

private let typedAndAddedProgram = """
import SwiftUI

struct ContentView: View {
    @State private var name = ""

    var body: some View {
        VStack {
            TextField("Name", text: $name)
            Button("Add") { name += "b" }
            Text("Name \\(name)")
        }
        .frame(width: 200)
        .onChange(of: name) { old, new in
            print("name '\\(old)' to '\\(new)'")
        }
    }
}
"""

@MainActor
private func first(_ live: LiveProgram) -> ViewNode {
    live.model.node ?? ViewNode(api: 0, arguments: [])
}

@MainActor
final class BatchLog {
    var sizes: [Int] = []
}

@MainActor
private func clearedFieldModel(logging batches: BatchLog = BatchLog()) throws -> (ProgramSession, ProgramModel, field: Int, clear: Int)? {
    guard case .compiled(let compiled) = compileProgram(source: clearedFieldProgram) else { return nil }
    let session = ProgramSession(compiled)
    guard case .rendered(let first) = session.outcome,
          let field = EngineControls.binding(at: 0, in: first)?.id,
          let clear = EngineControls.actionID(at: 0, in: first) else { return nil }
    let model = ProgramModel(node: first) { events in
        batches.sizes.append(events.count)
        if case .rendered(let view) = await session.handle(events) { return view }
        return nil
    }
    return (session, model, field, clear)
}

@MainActor
@Test("A binding write that arrives while nothing runs has drawn its tree when the write returns")
func aBindingWriteFinishesInsideItsEvent() async throws {
    let (session, model, field, _) = try #require(try clearedFieldModel())
    try await Task.sleep(for: defaultSlice * 3)
    model.write(field, .string("abc"))
    #expect(model.isIdle)
    #expect(model.node.flatMap { $0.boundValue(field) } == .string("abc"))
    #expect(model.pendingValue(field) == nil)
    #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
}

@MainActor
@Test("A write followed by its action, in either order, runs as one batch inside the event")
func aWriteWithItsActionRunsAsOneBatch() async throws {
    let batches = BatchLog()
    let (session, model, field, clear) = try #require(try clearedFieldModel(logging: batches))
    try await Task.sleep(for: defaultSlice * 3)
    model.write(field, .string("abc"), thenPerforming: clear)
    #expect(model.isIdle)
    #expect(batches.sizes == [2])
    #expect(model.node.flatMap { $0.boundValue(field) } == .string(""))
    #expect(model.epoch == 1, "the field showed the typed text and the tree did not change, so the epoch redraws it")
    model.write(field, .string("abcd"), committing: clear, first: true)
    #expect(model.isIdle)
    #expect(batches.sizes == [2, 2])
    #expect(model.node.flatMap { $0.boundValue(field) } == .string("abcd"))
    #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
}

@MainActor
@Test("A write that arrives while a batch runs waits for the next batch and keeps showing its value")
func aWriteDuringABatchWaitsForTheNextBatch() async throws {
    let source = try String(contentsOf: ConformanceLayout.repositoryRoot.appending(path: "Benchmarks/ui-long-action.swift"), encoding: .utf8)
    let (session, model, action) = try #require(liveModel(for: source))
    model.perform(action)
    #expect(!model.isIdle)
    let unknownBinding = 1_000_000
    model.write(unknownBinding, .bool(true))
    #expect(model.pendingValue(unknownBinding) == .bool(true))
    try await waitForIdle(model)
    #expect(model.isIdle)
    #expect(model.pendingValue(unknownBinding) == nil)
    #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
}

@MainActor
@Test("A write of a real binding that arrives while an action runs is written by the next batch")
func aRealWriteDuringABatchRunsInTheNextBatch() async throws {
    guard case .compiled(let compiled) = compileProgram(source: longActionBesideAToggleProgram) else {
        Issue.record("the program was rejected")
        return
    }
    let session = ProgramSession(compiled)
    guard case .rendered(let first) = session.outcome,
          let toggle = EngineControls.binding(at: 0, in: first)?.id,
          let action = EngineControls.actionID(at: 0, in: first) else {
        Issue.record("no view")
        return
    }
    let batches = BatchLog()
    let model = ProgramModel(node: first) { events in
        batches.sizes.append(events.count)
        if case .rendered(let view) = await session.handle(events) { return view }
        return nil
    }
    model.perform(action)
    #expect(!model.isIdle)
    model.write(toggle, .bool(true))
    #expect(!model.isIdle)
    #expect(model.pendingValue(toggle) == .bool(true))
    #expect(model.node.flatMap { $0.boundValue(toggle) } == .bool(false))
    try await waitForIdle(model)
    #expect(model.isIdle)
    #expect(batches.sizes == [1, 1])
    #expect(model.pendingValue(toggle) == nil)
    #expect(model.node.flatMap { $0.boundValue(toggle) } == .bool(true))
    #expect(session.takeOutput() == "ran with false\n")
    #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
}

private let longActionBesideAToggleProgram = """
import SwiftUI

func spin(_ count: Int) -> Int {
    var total = 0
    var i = 0
    while i < count {
        total += i % 7
        i += 1
    }
    return total
}

struct ContentView: View {
    @State private var isOn = false
    @State private var total = 0

    var body: some View {
        VStack {
            Toggle("On", isOn: $isOn)
            Button("Run") {
                total = spin(3_000_000)
                print("ran with", isOn)
            }
            Text("Total \\(total)")
        }
    }
}
"""

@MainActor
func waitForIdle(_ model: ProgramModel) async throws {
    let deadline = ContinuousClock.now + mainActorWaitLimit
    while !model.isIdle, ContinuousClock.now < deadline {
        try await Task.sleep(for: .milliseconds(5))
    }
}

@MainActor
@Test("A write reset in the same batch redraws once, and a kept write does not")
func aWriteResetInTheSameBatchRedraws() async throws {
    let (session, model, field, clear) = try #require(try clearedFieldModel())
    model.write(field, .string("abc"))
    try await waitForIdle(model)
    #expect(model.epoch == 0)
    #expect(model.node.flatMap { $0.boundValue(field) } == .string("abc"))
    model.write(field, .string("abcd"))
    model.perform(clear)
    try await waitForIdle(model)
    #expect(model.epoch == 0, "the field's node changed, so it redraws without the epoch")
    model.write(field, .string("x"), thenPerforming: clear)
    try await waitForIdle(model)
    #expect(model.epoch == 1)
    #expect(model.node.flatMap { $0.boundValue(field) } == .string(""))
    #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
}

@Test("A value Swift calls equal but draws differently is never merged away", arguments: [
    (ViewArgument.double(0.0), ViewArgument.double(-0.0)),
    (.string("e\u{301}"), .string("\u{e9}")),
    (.stringBinding(1, "e\u{301}"), .stringBinding(1, "\u{e9}")),
])
func aValueThatDrawsDifferentlyIsNeverMergedAway(old: ViewArgument, new: ViewArgument) {
    let before = stack([ViewNode(api: 1, arguments: [old]), text("same")])
    let after = stack([ViewNode(api: 1, arguments: [new]), text("other")])
    let (shared, _) = after.sharingUnchangedParts(of: before)
    guard case .views(let children)? = shared.arguments[1] else {
        Issue.record("expected children")
        return
    }
    let kept = children[0].arguments[0].map { Array("\($0)".utf8) }
    #expect(kept == Array("\(new)".utf8))
}

let mainActorWaitLimit = Duration.seconds(300)

private let buildVersionCommand: UInt32 = 0x32

func recordedSDKVersion(ofExecutable url: URL) -> String? {
    guard let data = try? Data(contentsOf: url), data.count >= 32 else { return nil }
    func word(at offset: Int) -> UInt32? {
        guard offset >= 0, offset + 4 <= data.count else { return nil }
        return data[data.startIndex + offset ..< data.startIndex + offset + 4]
            .reversed()
            .reduce(0) { $0 << 8 | UInt32($1) }
    }
    guard let commandCount = word(at: 16) else { return nil }
    var offset = 32
    for _ in 0..<commandCount {
        guard let command = word(at: offset), let size = word(at: offset + 4), size > 0 else { return nil }
        if command == buildVersionCommand, let sdk = word(at: offset + 16) {
            return "\(sdk >> 16).\((sdk >> 8) & 0xff)"
        }
        offset += Int(size)
    }
    return nil
}

func installedSDKVersion() throws -> String {
    let output = try ProcessRunner.runBlocking(
        executable: URL(fileURLWithPath: "/usr/bin/xcrun"),
        arguments: ["--sdk", "macosx", "--show-sdk-version"],
        timeout: 60
    )
    let parts = String(decoding: output.stdout, as: UTF8.self)
        .trimmingCharacters(in: .whitespacesAndNewlines)
        .split(separator: ".")
    return "\(parts.first ?? "0").\(parts.dropFirst().first ?? "0")"
}

@Test("paperplane records the installed SDK, so SwiftUI behaves as in swiftc builds")
func duiRecordsInstalledSDK() throws {
    let recorded = recordedSDKVersion(ofExecutable: paperplaneExecutable)
    #expect(recorded == (try installedSDKVersion()), "Set macOSSDKVersion in Package.swift to the installed SDK")
}

let selfFeedingCallbacksProgram = """
import SwiftUI

struct ContentView: View {
    @State private var count = 0
    @State private var flips = false
    @State private var ratio = Double.nan

    var body: some View {
        VStack {
            Text("count \\(count)")
            if flips {
                Text("a").onAppear { flips = false }
            } else {
                Text("b").onAppear { flips = true }
            }
        }
        .onChange(of: count) { count += 1 }
        .onChange(of: ratio) { count += 1 }
        .onAppear { count += 1 }
    }
}
"""

let fightingFocusProgram = """
import SwiftUI

struct ContentView: View {
    @FocusState private var flag: Bool
    @State private var first = ""
    @State private var second = ""

    var body: some View {
        VStack {
            TextField("First", text: $first).focused($flag)
            TextField("Second", text: $second).focused($flag)
        }
        .onAppear { flag = true }
        .onChange(of: flag) { flag.toggle() }
    }
}
"""

@MainActor
func checkSelfFeedingCallbacks(_ source: String = selfFeedingCallbacksProgram, animates: Bool = false) async throws {
    guard case .compiled(let compiled) = compileProgram(source: source), let live = LiveProgram(compiled, animates: animates) else {
        Issue.record("engine did not produce a view")
        return
    }
    var longestTurn = Duration.zero
    for _ in 0..<40 {
        let start = ContinuousClock.now
        try await Task.sleep(for: .milliseconds(25))
        longestTurn = max(longestTurn, ContinuousClock.now - start)
    }
    #expect(longestTurn < .milliseconds(500), "the main thread stalled for \(longestTurn)")
    #expect(live.image() != nil)
    live.closeWindow()
    _ = await live.waitUntilIdle(limit: .seconds(2))
    #expect(await live.finish() == LeakReport(liveObjects: 0, liveBytes: 0))
}

private func animationProgram(_ change: String, modifier: String = "") -> String {
    """
    import SwiftUI

    struct ContentView: View {
        @State private var wide = false

        var body: some View {
            VStack {
                Rectangle()
                    .fill(Color.blue)
                    .frame(width: wide ? 200 : 20, height: 20)
                    \(modifier)
                Button("Grow") { \(change) }
            }
            .frame(width: 240, height: 80)
        }
    }
    """
}

@MainActor
private func imageAfterPress(_ source: String) async throws -> Data? {
    guard case .compiled(let compiled) = compileProgram(source: source), let live = LiveProgram(compiled, animates: true) else {
        Issue.record("engine did not produce a view")
        return nil
    }
    #expect(await live.waitUntilIdle(limit: mainActorWaitLimit))
    #expect(live.perform(.press(0)))
    #expect(await live.waitUntilIdle(limit: mainActorWaitLimit))
    let image = live.image()
    live.closeWindow()
    _ = await live.waitUntilIdle(limit: .seconds(2))
    #expect(await live.finish() == LeakReport(liveObjects: 0, liveBytes: 0))
    return image
}

@MainActor
func checkAnimationsReachSwiftUI() async throws {
    let settled = try await imageAfterPress(animationProgram("wide.toggle()"))
    let explicit = try await imageAfterPress(animationProgram("withAnimation(.linear(duration: 3)) { wide.toggle() }"))
    let implicit = try await imageAfterPress(animationProgram("wide.toggle()", modifier: ".animation(.linear(duration: 3), value: wide)"))
    let withoutAnimation = try await imageAfterPress(animationProgram("withAnimation(nil) { wide.toggle() }"))
    #expect(settled != nil)
    #expect(explicit != settled, "withAnimation drew the final frame at once")
    #expect(implicit != settled, "animation(_:value:) drew the final frame at once")
    #expect(withoutAnimation == settled, "withAnimation(nil) animated")
}

let repeatingAnimationProgram = """
import SwiftUI

struct ContentView: View {
    @State private var pulse = false

    var body: some View {
        Circle()
            .frame(width: 20, height: 20)
            .scaleEffect(pulse ? 1.5 : 1)
            .animation(.easeInOut(duration: 0.0001).repeatForever(autoreverses: true), value: pulse)
            .onAppear { withAnimation(.linear(duration: 0).speed(0).repeatCount(1_000_000_000)) { pulse = true } }
    }
}
"""

private let extremeAnimations = [
    ".linear(duration: 0)", ".linear(duration: -1)", ".linear(duration: 1_000_000_000)", ".easeIn(duration: 0.000_000_001)",
    ".easeOut.speed(0)", ".easeInOut.speed(-1)", ".easeInOut.speed(1_000_000_000)", ".linear(duration: 0.001).speed(0.000_000_001)",
    ".linear.repeatCount(0)", ".linear.repeatCount(-1)", ".linear(duration: 0.000_000_001).repeatCount(1_000_000_000, autoreverses: true)",
    ".linear.delay(-1_000_000_000)", ".linear.delay(1_000_000_000)", ".linear(duration: 0).repeatForever(autoreverses: false)",
    ".spring(response: 0, dampingFraction: 0)", ".spring(response: -1, dampingFraction: -1, blendDuration: -1)",
    ".spring(response: 1_000_000_000, dampingFraction: 1_000_000_000)", ".spring(duration: 0, bounce: 1_000_000_000)",
    ".bouncy(duration: -1, extraBounce: -1_000_000_000)", ".snappy(duration: 0, extraBounce: 1_000_000_000)",
    ".smooth(duration: 1_000_000_000, extraBounce: -1)", ".interpolatingSpring(mass: 0, stiffness: 0, damping: 0)",
    ".interpolatingSpring(mass: -1, stiffness: 1_000_000_000, damping: -1_000_000_000, initialVelocity: 1_000_000_000)",
    ".interactiveSpring(response: 0, dampingFraction: 0, blendDuration: 0)", ".timingCurve(-1, 1_000_000_000, 0, -1_000_000_000, duration: 0)",
    ".default.logicallyComplete(after: -1)",
]

let extremeAnimationsProgram = """
import SwiftUI

struct ContentView: View {
    @State private var on = false

    var body: some View {
        VStack {
            \(extremeAnimations.map { animation in
                "Rectangle().frame(width: on ? 40 : 10, height: 4).opacity(on ? 1 : 0.2).animation(\(animation), value: on)"
            }.joined(separator: "\n            "))
            if on {
                \(extremeAnimations.map { animation in
                    "Text(\"x\").transition(AnyTransition.scale(scale: 1_000_000_000, anchor: .top).animation(\(animation)))"
                }.joined(separator: "\n                "))
            }
        }
        .onAppear {
            \(extremeAnimations.map { animation in "withAnimation(\(animation)) { on.toggle() }" }.joined(separator: "\n            "))
            on.toggle()
        }
    }
}
"""
