import Engine
import EngineBytecode
import EngineHarness
import EngineSwiftUI
import EngineVM
import Foundation
import SwiftUI
import Testing
import ViewSnapshot

private let taskRowsProgram = """
import SwiftUI

struct Row: View {
    let number: Int

    var body: some View {
        Text(verbatim: "Row \\(number)")
            .frame(height: 30)
            .task {
                print("start", number)
                do {
                    try await Task.sleep(for: .seconds(1000))
                } catch {
                    print("cancel", number)
                }
            }
    }
}

struct ContentView: View {
    var body: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                ForEach(0..<5000, id: \\.self) { number in
                    Row(number: number)
                }
            }
        }
        .frame(width: 300, height: 200)
    }
}
"""

private let trapOnScrollProgram = """
import SwiftUI

struct Row: View {
    let number: Int
    let limits = [10, 20, 30]

    var body: some View {
        Text(verbatim: "Row \\(number) limit \\(number < 3000 ? limits[number % 3] : limits[number])")
            .frame(height: 30)
    }
}

struct ContentView: View {
    var body: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                ForEach(0..<5000, id: \\.self) { number in
                    Row(number: number)
                }
            }
        }
        .frame(width: 300, height: 200)
    }
}
"""

private func numbers(after word: String, in output: String) -> Set<Int> {
    Set(output.split(separator: "\n").compactMap { line in
        let parts = line.split(separator: " ")
        guard parts.count == 2, parts[0] == word else { return nil }
        return Int(parts[1])
    })
}

@MainActor
private func waitForOutput(_ live: LiveProgram, _ output: inout String, until isDone: (String) -> Bool) async {
    let deadline = ContinuousClock.now + .seconds(10)
    while !isDone(output), ContinuousClock.now < deadline {
        try? await Task.sleep(for: .milliseconds(20))
        output += live.session.takeOutput()
    }
}

@MainActor
func checkLazyRowTasksFollowScrolling() async throws {
    guard case .compiled(let compiled) = compileProgram(source: taskRowsProgram) else {
        Issue.record("program was rejected")
        return
    }
    let live = try #require(LiveProgram(compiled, showsNavigationBars: false))
    var output = ""
    await waitForOutput(live, &output) { numbers(after: "start", in: $0).count >= 7 }
    let first = numbers(after: "start", in: output)
    #expect(first == Set(0..<first.count) && first.count >= 7 && first.count <= 8, "\(first.sorted())")
    output = ""
    #expect(live.perform(.scroll(to: 3000)))
    await waitForOutput(live, &output) { numbers(after: "cancel", in: $0) == first }
    #expect(numbers(after: "cancel", in: output) == first)
    #expect(numbers(after: "start", in: output).allSatisfy { $0 >= 100 && $0 < 108 })
    output = ""
    #expect(live.perform(.scroll(to: 0)))
    await waitForOutput(live, &output) { numbers(after: "start", in: $0) == first }
    #expect(numbers(after: "start", in: output) == first)
    #expect(live.session.failure == nil)
    live.closeWindow()
    _ = await live.finish()
}

@MainActor
func checkATrapInARowReachedOnlyByScrolling() async throws {
    guard case .compiled(let compiled) = compileProgram(source: trapOnScrollProgram) else {
        Issue.record("program was rejected")
        return
    }
    let live = try #require(LiveProgram(compiled, showsNavigationBars: false))
    #expect(await live.waitUntilIdle())
    #expect(live.session.failure == nil)
    #expect(live.perform(.scroll(to: 30 * 2900)))
    #expect(await live.waitUntilIdle())
    #expect(live.session.failure == nil)
    #expect(live.perform(.scroll(to: 30 * 3100)))
    let deadline = ContinuousClock.now + .seconds(10)
    while live.model.failure == nil, ContinuousClock.now < deadline {
        try await Task.sleep(for: .milliseconds(20))
    }
    #expect(live.model.failure?.reason == .indexOutOfRange)
    #expect(live.model.failure?.line == 8, "\(String(describing: live.model.failure))")
    live.closeWindow()
    _ = await live.finish()
}

private let plainRowsProgram = """
import SwiftUI

struct ContentView: View {
    @State private var taps = 0

    var body: some View {
        VStack(spacing: 0) {
            Button("Tap \\(taps)") { taps += 1 }
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(0..<5000, id: \\.self) { number in
                        Text(verbatim: "Row \\(number) taps \\(taps)")
                            .frame(width: 140, height: 30)
                    }
                }
            }
        }
        .frame(width: 150, height: 230)
    }
}
"""

@MainActor
private func press(_ model: ProgramModel) async throws {
    let action = try #require(model.node.flatMap { EngineControls.actionID(at: 0, in: $0) })
    model.perform(action)
    try await waitForIdle(model)
}

@MainActor
private func lazyModel(_ source: String) throws -> (ProgramSession, ProgramModel) {
    guard case .compiled(let compiled) = compileProgram(source: source) else { throw CancellationError() }
    let session = ProgramSession(compiled, lazyRows: .onDemand)
    guard case .rendered(let first) = session.outcome else { throw CancellationError() }
    let model = ProgramModel(
        node: first,
        updates: session.updates,
        liveTasks: { session.liveTaskCount },
        failure: { session.failure },
        lazyRows: session.lazyRowHandlers
    )
    session.taskReady = { [weak model] event in model?.deliver(event) }
    session.taskFinished = { [weak model] token in model?.finishTask(token) }
    return (session, model)
}

@MainActor
func checkTwoProgramViewsOfOneLazyModelDrawRows() async throws {
    let (session, model) = try lazyModel(plainRowsProgram)
    let shown = LiveSnapshot(HStack(spacing: 0) { ProgramView(model: model); ProgramView(model: model) })
    _ = shown.image()
    try await press(model)
    let both = shown.image()
    shown.finish()
    let (leftSession, left) = try lazyModel(plainRowsProgram)
    let (rightSession, right) = try lazyModel(plainRowsProgram)
    let separate = LiveSnapshot(HStack(spacing: 0) { ProgramView(model: left); ProgramView(model: right) })
    _ = separate.image()
    try await press(left)
    try await press(right)
    let expected = separate.image()
    separate.finish()
    #expect(both != nil && both == expected, "one of the two views of one model drew blank rows")
    for running in [session, leftSession, rightSession] {
        _ = running.close()
    }
}

@MainActor
private final class ShownLazyModel: ObservableObject {
    @Published var model: ProgramModel

    init(_ model: ProgramModel) {
        self.model = model
    }
}

private struct LazyModelSwitcher: View {
    @ObservedObject var shown: ShownLazyModel

    var body: some View {
        ProgramView(model: shown.model)
    }
}

@MainActor
func checkANewModelInTheSameViewDrawsItsRows() async throws {
    let (firstSession, first) = try lazyModel(plainRowsProgram)
    let (secondSession, second) = try lazyModel(plainRowsProgram)
    let shown = ShownLazyModel(first)
    let live = LiveSnapshot(LazyModelSwitcher(shown: shown))
    _ = live.image()
    shown.model = second
    _ = live.image()
    try await press(second)
    let swapped = live.image()
    live.finish()
    let (freshSession, fresh) = try lazyModel(plainRowsProgram)
    let alone = LiveSnapshot(ProgramView(model: fresh))
    _ = alone.image()
    try await press(fresh)
    let expected = alone.image()
    alone.finish()
    #expect(swapped != nil && swapped == expected, "the view kept the first model's leases and drew blank rows")
    #expect(secondSession.failure == nil)
    for running in [firstSession, secondSession, freshSession] {
        _ = running.close()
    }
}

private func labelledRowsProgram(_ label: String) -> String {
    """
    import SwiftUI

    struct ContentView: View {
        @State private var changed = false

        var body: some View {
            VStack(spacing: 0) {
                Button("Change") { changed.toggle() }
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(0..<5000, id: \\.self) { number in
                            Text(verbatim: changed ? "\(label) \\(number) changed" : "\(label) \\(number)")
                                .frame(width: 140, height: 30)
                        }
                    }
                }
            }
            .frame(width: 150, height: 230)
        }
    }
    """
}

@MainActor
func checkASwappedModelNeverDrawsTheOldModelsRows() async throws {
    let (firstSession, first) = try lazyModel(labelledRowsProgram("A"))
    let (secondSession, second) = try lazyModel(labelledRowsProgram("B"))
    let shown = ShownLazyModel(first)
    let live = LiveSnapshot(HStack(spacing: 0) { ProgramView(model: first); LazyModelSwitcher(shown: shown) })
    _ = live.image()
    shown.model = second
    _ = live.image()
    try await press(first)
    _ = live.image()
    let swapped = live.image()
    live.finish()
    let (leftSession, left) = try lazyModel(labelledRowsProgram("A"))
    let (rightSession, right) = try lazyModel(labelledRowsProgram("B"))
    let separate = LiveSnapshot(HStack(spacing: 0) { ProgramView(model: left); ProgramView(model: right) })
    _ = separate.image()
    try await press(left)
    let expected = separate.image()
    separate.finish()
    #expect(swapped != nil && swapped == expected, "after the swap, the view showing B drew rows of A when A published")
    for running in [firstSession, secondSession, leftSession, rightSession] {
        _ = running.close()
    }
}

@MainActor
func checkScrollingRunsNoProgramCodeButRowBuilds() async throws {
    guard case .compiled(let compiled) = compileProgram(source: plainRowsProgram) else {
        Issue.record("program was rejected")
        return
    }
    let live = try #require(LiveProgram(compiled, showsNavigationBars: false))
    #expect(await live.waitUntilIdle())
    let batches = live.session.lazyRowHandlers.completedBatches()
    let builds = live.session.lazyRowBuilds
    for step in 1...20 {
        #expect(live.perform(.scroll(to: Double(step) * 600)))
        #expect(await live.waitUntilIdle())
    }
    #expect(live.session.lazyRowHandlers.completedBatches() == batches, "scrolling ran \(live.session.lazyRowHandlers.completedBatches() - batches) batches")
    #expect(live.session.lazyRowBuilds > builds + 100)
    #expect(live.session.failure == nil)
    live.closeWindow()
    _ = await live.finish()
}


private let slowAppearingRowsProgram = """
import SwiftUI

func label(_ number: Int) -> String {
    var text = ""
    for part in 0..<12000 {
        text = "\\(number) \\(part)"
    }
    return text
}

struct SlowRow: View {
    let number: Int

    var body: some View {
        Text(verbatim: "Row \\(label(number))")
            .frame(height: 30)
            .onAppear { print("appear", number) }
            .onDisappear { print("disappear", number) }
    }
}

struct ContentView: View {
    var body: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                ForEach(0..<5000, id: \\.self) { number in
                    SlowRow(number: number)
                }
            }
        }
        .frame(width: 300, height: 200)
    }
}
"""

@MainActor
func checkDeferredRowsBuiltOffscreenDoNotAppear() async throws {
    guard case .compiled(let compiled) = compileProgram(source: slowAppearingRowsProgram) else {
        Issue.record("program was rejected")
        return
    }
    let live = try #require(LiveProgram(compiled, showsNavigationBars: false))
    #expect(await live.waitUntilIdle())
    #expect(live.perform(.scroll(to: 30_000)))
    #expect(live.perform(.scroll(to: 60_000)))
    #expect(await live.waitUntilIdle())
    try await Task.sleep(for: .milliseconds(300))
    #expect(await live.waitUntilIdle())
    var balance: [Int: Int] = [:]
    let output = live.session.takeOutput()
    for line in output.split(separator: "\n") {
        let parts = line.split(separator: " ")
        guard parts.count == 2, let number = Int(parts[1]) else { continue }
        balance[number, default: 0] += parts[0] == "appear" ? 1 : -1
    }
    let shown = Set(balance.filter { $0.value != 0 }.keys)
    #expect(shown == Set(2000...2006), "rows counted as shown: \(shown.sorted())")
    #expect(balance.values.allSatisfy { $0 == 0 || $0 == 1 })
    #expect(live.session.failure == nil)
    live.closeWindow()
    _ = await live.finish()
}

@MainActor
func checkRowStateOutlivesForcedDeferral() async throws {
    let url = ConformanceLayout.conformanceRoot.appending(path: "Interactive/lazy-rows-toggle-state-after-15-scroll-steps.swift")
    guard case .compiled(let compiled) = compileProgram(source: try String(contentsOf: url, encoding: .utf8)) else {
        Issue.record("program was rejected")
        return
    }
    let live = try #require(LiveProgram(compiled, showsNavigationBars: false))
    #expect(await live.waitUntilIdle())
    #expect(live.perform(.toggle(0, to: true)))
    #expect(await live.waitUntilIdle())
    let toggled = live.image()
    live.session.lazyRowTurnLimits = LazyRowTurnLimits(steps: maximumLazyRowStepsPerTurn, buildTime: .zero, sizingTime: .zero)
    let deferralsBefore = live.session.takeLazyRowStatistics().deferrals
    var deferrals = 0
    for step in 1...15 {
        #expect(live.perform(.scroll(to: Double(step) * 600)))
        #expect(await live.waitUntilIdle())
        deferrals += live.session.takeLazyRowStatistics().deferrals
    }
    let leased = live.session.leasedLazyRowCount
    #expect(live.perform(.scroll(to: 0)))
    #expect(await live.waitUntilIdle())
    let back = live.image()
    #expect(deferralsBefore >= 0 && deferrals > 100, "forced deferral deferred only \(deferrals) rows")
    #expect(toggled != nil && back == toggled, "row 0's state was dropped after 15 steps with every turn deferring rows; \(leased) rows were leased at step 15, where a compiled program keeps 347")
    #expect(live.session.failure == nil)
    live.closeWindow()
    _ = await live.finish()
}

@MainActor
func checkForcedDeferralKeepsStateWhileTheLeaseLives() async throws {
    let url = ConformanceLayout.conformanceRoot.appending(path: "Interactive/lazy-rows-toggle-state-after-15-scroll-steps.swift")
    guard case .compiled(let compiled) = compileProgram(source: try String(contentsOf: url, encoding: .utf8)) else {
        Issue.record("program was rejected")
        return
    }
    let live = try #require(LiveProgram(compiled, showsNavigationBars: false))
    #expect(await live.waitUntilIdle())
    #expect(live.perform(.toggle(0, to: true)))
    #expect(await live.waitUntilIdle())
    let toggled = live.image()
    live.session.lazyRowTurnLimits = LazyRowTurnLimits(steps: maximumLazyRowStepsPerTurn, buildTime: .zero, sizingTime: .zero)
    _ = live.session.takeLazyRowStatistics()
    let forced = live.session.lazyRowTurnLimits
    #expect(live.perform(.scroll(to: 240)))
    #expect(await live.waitUntilIdle())
    let leaseLives = live.session.holdsLazyRowLease(for: .number(0))
    live.session.lazyRowTurnLimits = .stepsOnly
    #expect(live.perform(.scroll(to: 0)))
    #expect(await live.waitUntilIdle())
    if leaseLives {
        #expect(toggled != nil && live.image() == toggled, "row 0's lease lived through a deferred scroll step but its state was dropped")
    }
    live.session.lazyRowTurnLimits = forced
    for step in 1...15 {
        #expect(live.perform(.scroll(to: Double(step) * 600)))
        #expect(await live.waitUntilIdle())
    }
    let deferrals = live.session.takeLazyRowStatistics().deferrals
    let leased = live.session.leasedLazyRowCount
    #expect(deferrals > 100, "forced deferral deferred only \(deferrals) rows")
    #expect(leased > 0 && leased < 347, "with every turn deferring rows, \(leased) rows stay leased after 15 steps; the accepted difference documents fewer than a compiled program's 347")
    #expect(live.session.failure == nil)
    live.closeWindow()
    #expect(await live.finish() == LeakReport(liveObjects: 0, liveBytes: 0))
}

struct CompiledLeaseCount: Sendable, CustomTestStringConvertible {
    let file: String
    let leases: Int

    var testDescription: String { file }
}

let compiledLeaseCounts = [
    CompiledLeaseCount(file: "Interactive/lazy-rows-state-cache-boundary.swift", leases: 347),
    CompiledLeaseCount(file: "Interactive/lazy-rows-state-cache-boundary-over-an-int-array.swift", leases: 347),
    CompiledLeaseCount(file: "Interactive/lazy-rows-state-cache-boundary-over-identifiable-items.swift", leases: 347),
    CompiledLeaseCount(file: "Interactive/lazy-rows-state-cache-boundary-over-string-keys.swift", leases: 347),
    CompiledLeaseCount(file: "KnownDivergences/lazy-rows-state-cache-boundary-after-ten-siblings.swift", leases: 288),
]

struct LazyRowBridgeCase: Sendable, CustomTestStringConvertible {
    let name: String
    let shape: BridgeShape
    let spendsTheBudget: Bool

    var testDescription: String { name }

    @MainActor
    func ledger() -> TypedChainLedger? {
        spendsTheBudget ? TypedChainLedger(limit: 0) : nil
    }

    static let all = [
        LazyRowBridgeCase(name: "typed slots", shape: .typed, spendsTheBudget: false),
        LazyRowBridgeCase(name: "erased", shape: .erased, spendsTheBudget: false),
        LazyRowBridgeCase(name: "typed children with the budget spent", shape: .typedChildren, spendsTheBudget: true),
    ]
}

@MainActor
func checkOnAppearWritingRowsKeepTheCompiledLeases(_ expected: CompiledLeaseCount, shape: BridgeShape = .processDefault, ledger: TypedChainLedger? = nil) async throws {
    let file = expected.file
    let url = ConformanceLayout.conformanceRoot.appending(path: file)
    guard case .compiled(let compiled) = compileProgram(source: try String(contentsOf: url, encoding: .utf8)) else {
        Issue.record("program was rejected")
        return
    }
    let live = try #require(LiveProgram(compiled, showsNavigationBars: false, bridgeShape: shape, typedChainLedger: ledger))
    #expect(await live.waitUntilIdle())
    for step in 1...17 {
        #expect(live.perform(.scroll(to: Double(step) * 600)))
        #expect(await live.waitUntilIdle())
    }
    let leased = live.session.leasedLazyRowCount
    #expect(leased == expected.leases, "\(file) in the \(shape) shape: SwiftUI keeps \(leased) rows leased after 17 steps of 600 points where a compiled build keeps \(expected.leases); a view between the lazy stack and the lazy rows ForEach probably sees an input change on a publish that changed only the rows")
    #expect(live.session.failure == nil)
    live.closeWindow()
    _ = await live.finish()
}

private let markedRowsProgram = """
import SwiftUI

struct ContentView: View {
    @State private var outside = 0
    @State private var marked = -1

    var body: some View {
        VStack(spacing: 0) {
            Button("Outside \\(outside)") { outside += 1 }
            Button("Mark") { marked = 2 }
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(0..<5000, id: \\.self) { number in
                        Text(verbatim: number == marked ? "Row \\(number) marked" : "Row \\(number)")
                            .frame(width: 140, height: 30)
                    }
                }
            }
        }
        .frame(width: 150, height: 260)
    }
}
"""

@MainActor
private func press(_ model: ProgramModel, at position: Int) async throws {
    let action = try #require(model.node.flatMap { EngineControls.actionID(at: position, in: $0) })
    model.perform(action)
    try await waitForIdle(model)
}

@MainActor
private func slotBodies(_ model: ProgramModel) -> Int {
    #if DEBUG
    model.lazyRowSlotBodies
    #else
    0
    #endif
}

@MainActor
func checkALazyRowRedrawsOnlyWhenItsContentChanges() async throws {
    let (session, model) = try lazyModel(markedRowsProgram)
    let live = LiveSnapshot(ProgramView(model: model))
    let first = live.image()
    let beforeOutside = slotBodies(model)
    try await press(model, at: 0)
    let outside = live.image()
    let afterOutside = slotBodies(model)
    try await press(model, at: 1)
    let marked = live.image()
    let afterMark = slotBodies(model)
    live.finish()
    #expect(first != nil && outside != first && marked != outside)
    #if DEBUG
    #expect(afterOutside == beforeOutside, "a press that changed no row re-ran \(afterOutside - beforeOutside) row slot bodies")
    #expect(afterMark > afterOutside && afterMark - afterOutside <= 2, "marking one row re-ran \(afterMark - afterOutside) row slot bodies")
    #endif
    #expect(session.failure == nil)
    _ = session.close()
}

private let rowsMarkedByAnOnAppearProgram = """
import SwiftUI

struct ContentView: View {
    @State private var showsMarker = false
    @State private var marked = -1

    var body: some View {
        VStack(spacing: 0) {
            Button("Mark") { showsMarker = true }
            if showsMarker {
                Text("marker").onAppear { marked = 2 }
            }
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(0..<5000, id: \\.self) { number in
                        Text(verbatim: number == marked ? "Row \\(number) marked" : "Row \\(number)")
                            .frame(width: 140, height: 30)
                    }
                }
            }
        }
        .frame(width: 150, height: 260)
    }
}
"""

private func holdsText(_ text: String, _ node: ViewNode?) -> Bool {
    guard let node else { return false }
    return node.arguments.contains { argument in
        switch argument {
        case .string(let value)?: value == text
        case .view(let child)?: holdsText(text, child)
        case .views(let children)?: children.contains { holdsText(text, $0) }
        default: false
        }
    }
}

@MainActor
func checkALazyRowChangedByAnOnAppearRedrawsOnlyItsSlot() async throws {
    let (session, model) = try lazyModel(rowsMarkedByAnOnAppearProgram)
    let live = LiveSnapshot(ProgramView(model: model))
    let first = live.image()
    let before = slotBodies(model)
    try await press(model, at: 0)
    let deadline = ContinuousClock.now + .seconds(10)
    while !model.isSettled || !holdsText("Row 2 marked", model.node), ContinuousClock.now < deadline {
        try await Task.sleep(for: .milliseconds(5))
    }
    let marked = live.image()
    let after = slotBodies(model)
    live.finish()
    #expect(first != nil && marked != first)
    #if DEBUG
    #expect(after > before && after - before <= 2, "an onAppear that marked one row re-ran \(after - before) row slot bodies")
    #endif
    #expect(session.failure == nil)
    _ = session.close()
}

private let twoListsMarkedByAnOnAppearProgram = """
import SwiftUI

struct ContentView: View {
    @State private var marked = -1

    var body: some View {
        VStack(spacing: 0) {
            Text("marked \\(marked)")
            HStack(spacing: 0) {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(0..<5000, id: \\.self) { number in
                            Text(verbatim: number == marked ? "A \\(number) marked" : "A \\(number)")
                                .frame(width: 100, height: 30)
                        }
                    }
                }
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(0..<5000, id: \\.self) { number in
                            Text(verbatim: "B \\(number)")
                                .frame(width: 100, height: 30)
                        }
                    }
                }
            }
        }
        .frame(width: 220, height: 260)
        .task {
            try? await Task.sleep(for: .milliseconds(400))
            marked = 2
        }
    }
}
"""

@MainActor
private func siteBodies(_ model: ProgramModel) -> [Int: Int] {
    #if DEBUG
    model.lazyRowSiteBodies
    #else
    [:]
    #endif
}

@MainActor
func checkAnInPassDeliveryRerunsOnlyItsOwnLazySite() async throws {
    let (session, model) = try lazyModel(twoListsMarkedByAnOnAppearProgram)
    let live = LiveSnapshot(ProgramView(model: model))
    _ = live.image()
    try await Task.sleep(for: .milliseconds(150))
    _ = live.image()
    let before = siteBodies(model)
    #expect(!holdsText("A 2 marked", model.node), "the task marked the row before the first count")
    let deadline = ContinuousClock.now + .seconds(10)
    while !model.isSettled || !holdsText("A 2 marked", model.node), ContinuousClock.now < deadline {
        try await Task.sleep(for: .milliseconds(5))
    }
    _ = live.image()
    let after = siteBodies(model)
    live.finish()
    #if DEBUG
    let grown = after.filter { $0.value > before[$0.key, default: 0] }.keys
    #expect(before.count == 2)
    #expect(grown.count == 1, "an in-pass delivery to one lazy site reran \(grown.count) sites' views: \(before) to \(after)")
    #endif
    #expect(session.failure == nil)
    _ = session.close()
}

private let tintedRowsProgram = """
import SwiftUI

struct ContentView: View {
    var body: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                ForEach(0..<5000, id: \\.self) { number in
                    Text(verbatim: "Row \\(number)")
                        .foregroundStyle(.red)
                        .frame(width: 140, height: 30)
                }
            }
        }
        .frame(width: 150, height: 230)
    }
}
"""

@MainActor
private final class ShownTokens: ObservableObject {
    @Published var tokens = DesignTokens()
}

private struct TokenSwitcher: View {
    let model: ProgramModel
    @ObservedObject var shown: ShownTokens

    var body: some View {
        ProgramView(model: model, tokens: shown.tokens)
    }
}

@MainActor
func checkLazyRowsFollowATokenChange() async throws {
    let green = DesignTokens(colors: ["red": .green])
    let (session, model) = try lazyModel(tintedRowsProgram)
    let shown = ShownTokens()
    let live = LiveSnapshot(TokenSwitcher(model: model, shown: shown))
    let red = live.image()
    shown.tokens = green
    let switched = live.image()
    live.finish()
    let (freshSession, fresh) = try lazyModel(tintedRowsProgram)
    let alone = LiveSnapshot(ProgramView(model: fresh, tokens: green))
    let expected = alone.image()
    alone.finish()
    #expect(red != nil && switched != red, "the rows kept the old tokens")
    #expect(switched == expected, "the rows drew differently from a view made with the new tokens")
    for running in [session, freshSession] {
        _ = running.close()
    }
}

private let hiddenListProgram = """
import SwiftUI

struct ContentView: View {
    @State private var shows = true

    var body: some View {
        VStack(spacing: 0) {
            Button("Hide") { shows = false }
            if shows {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        ForEach(0..<5000, id: \\.self) { number in
                            Text(verbatim: "Row \\(number)")
                                .frame(width: 140, height: 30)
                        }
                    }
                }
            }
        }
        .frame(width: 150, height: 260)
    }
}
"""

@MainActor
func checkALazySiteThatLeavesTheTreeIsDropped() async throws {
    let (session, model) = try lazyModel(hiddenListProgram)
    let live = LiveSnapshot(ProgramView(model: model))
    let shown = live.image()
    #expect(model.lazyRowSiteCount == 1)
    try await press(model, at: 0)
    let hidden = live.image()
    live.finish()
    #expect(shown != nil && hidden != shown)
    #expect(model.lazyRowSiteCount == 0, "a lazy site that left the tree still holds \(model.lazyRowSiteCount) delivered row lists")
    #expect(session.failure == nil)
    _ = session.close()
}

private let longListProgram = """
import SwiftUI

struct Row: View {
    let number: Int

    var body: some View {
        HStack {
            Text("Row \\(number)")
            Spacer()
            Text(number.isMultiple(of: 3) ? "third" : "")
        }
    }
}

struct ContentView: View {
    var body: some View {
        List(0..<10_000, id: \\.self) { number in
            Row(number: number)
        }
        .frame(width: 320, height: 420)
    }
}
"""

@MainActor
func checkTheFirstFrameOfALongListDefersNoRow() async throws {
    guard case .compiled(let compiled) = compileProgram(source: longListProgram) else {
        Issue.record("program was rejected")
        return
    }
    let live = try #require(LiveProgram(compiled, showsNavigationBars: false, lazyRowLimits: .stepsOnly))
    #expect(await live.waitUntilIdle())
    let statistics = live.session.takeLazyRowStatistics()
    #expect(statistics.deferrals == 0, "the first frame deferred \(statistics.deferrals) rows")
    #expect(statistics.builds > 5 && statistics.builds < 40, "the first frame built \(statistics.builds) rows")
    #expect(live.session.failure == nil)
    live.closeWindow()
    _ = await live.finish()
}

@MainActor
private func contentHeights(_ compiled: CompiledProgram, limits: LazyRowTurnLimits) async throws -> (heights: [CGFloat], deferrals: Int) {
    let live = try #require(LiveProgram(compiled, showsNavigationBars: false, lazyRowLimits: limits))
    #expect(await live.waitUntilIdle())
    var heights = [live.largestScrolledContentHeight]
    for offset in [3_000.0, 30_000.0, 0.0] {
        #expect(live.perform(.scroll(to: offset)))
        #expect(await live.waitUntilIdle())
        heights.append(live.largestScrolledContentHeight)
    }
    let deferrals = live.session.takeLazyRowStatistics().deferrals
    #expect(live.session.failure == nil)
    live.closeWindow()
    _ = await live.finish()
    return (heights, deferrals)
}

@MainActor
func checkDeferredListRowsKeepTheContentEstimate() async throws {
    guard case .compiled(let compiled) = compileProgram(source: longListProgram) else {
        Issue.record("program was rejected")
        return
    }
    let undeferred = try await contentHeights(compiled, limits: .stepsOnly)
    let deferred = try await contentHeights(compiled, limits: LazyRowTurnLimits(steps: maximumLazyRowStepsPerTurn, buildTime: .zero, sizingTime: .zero))
    #expect(undeferred.deferrals == 0)
    #expect(deferred.deferrals > 20, "forced deferral deferred only \(deferred.deferrals) rows")
    for (expected, found) in zip(undeferred.heights, deferred.heights) {
        #expect(expected > 0 && abs(found - expected) <= expected / 100, "content height \(found) where rows that never defer give \(expected)")
    }
}

private let valueLinkListProgram = """
import SwiftUI

struct Detail: View {
    let number: Int

    var body: some View {
        Text("Detail \\(number)")
            .onAppear { print("showing \\(number)") }
    }
}

struct ContentView: View {
    var body: some View {
        NavigationStack {
            List(0..<5000, id: \\.self) { number in
                NavigationLink(value: number) {
                    Text(verbatim: "Row \\(number)")
                }
            }
            .navigationDestination(for: Int.self) { number in
                Detail(number: number)
            }
        }
        .frame(width: 320, height: 300)
    }
}
"""

private func linkPositions(in root: ViewNode) -> [(position: Int, text: String)] {
    var found: [(Int, String)] = []
    var position = 0
    func visit(_ node: ViewNode) {
        for argument in node.argumentsShownToTheUser {
            switch argument {
            case .action? where !node.runsItsActionWithoutAUser:
                let text = node.views(0).flatMap { child in strings(in: child) }.first { $0.hasPrefix("Row ") }
                if let text { found.append((position, text)) }
                position += 1
            case .view(let child)?: visit(child)
            case .views(let children)?: children.forEach(visit)
            default: break
            }
        }
    }
    visit(root)
    return found
}

private func strings(in node: ViewNode) -> [String] {
    node.arguments.flatMap { argument -> [String] in
        switch argument {
        case .string(let text)?: [text]
        case .view(let child)?: strings(in: child)
        case .views(let children)?: children.flatMap(strings)
        default: []
        }
    }
}

@MainActor
func checkAValueLinkInARowBuiltAfterAScrollPushesItsDestination() async throws {
    guard case .compiled(let compiled) = compileProgram(source: valueLinkListProgram) else {
        Issue.record("program was rejected")
        return
    }
    let live = try #require(LiveProgram(compiled, showsNavigationBars: false, lazyRowLimits: .stepsOnly))
    #expect(await live.waitUntilIdle())
    let firstRows = Set(linkPositions(in: try #require(live.controlTree)).map(\.text))
    #expect(live.perform(.scroll(to: 30_000)))
    #expect(await live.waitUntilIdle())
    let scrolled = linkPositions(in: try #require(live.controlTree))
    let built = scrolled.filter { !firstRows.contains($0.text) && Int($0.text.dropFirst(4)).map { $0 > 1000 } == true }
    let late = try #require(built.isEmpty ? nil : built[built.count / 2])
    #expect(live.perform(.press(late.position)))
    #expect(await live.waitUntilIdle())
    var output = ""
    await waitForOutput(live, &output) { $0.contains("showing") }
    #expect(output == "showing \(late.text.dropFirst(4))\n", "pressing \(late.text) printed \(output)")
    #expect(live.session.failure == nil)
    live.closeWindow()
    _ = await live.finish()
}

private func alternatingJumpsProgram(rows: Int) -> String {
    """
    import SwiftUI

    struct ContentView: View {
        @State private var target = 0

        var body: some View {
            ScrollViewReader { proxy in
                List(0..<\(rows), id: \\.self) { number in
                    HStack {
                        Text("Row \\(number)")
                        Spacer()
                        Text(number.isMultiple(of: 3) ? "third" : "")
                    }
                }
                .onChange(of: target) {
                    proxy.scrollTo(target, anchor: .top)
                }
            }
            .frame(width: 320, height: 420)
            .task {
                for round in 0..<40 {
                    try? await Task.sleep(for: .milliseconds(50))
                    target = round.isMultiple(of: 2) ? \(rows - 1) : 0
                }
            }
        }
    }
    """
}

@MainActor
private func longestGap(of live: LiveProgram, for duration: Duration) async -> Duration {
    let end = ContinuousClock.now + duration
    var last = ContinuousClock.now
    var longest = Duration.zero
    while last < end, live.session.failure == nil {
        try? await Task.sleep(for: .milliseconds(2))
        let now = ContinuousClock.now
        longest = max(longest, now - last)
        last = now
    }
    return longest
}

@MainActor
func checkAListJumpingBetweenItsEndsKeepsTheMainThreadResponsive(rows: Int) async throws {
    guard case .compiled(let compiled) = compileProgram(source: alternatingJumpsProgram(rows: rows)) else {
        Issue.record("program was rejected")
        return
    }
    guard rows <= maximumLazyListRows else {
        let session = ProgramSession(compiled, lazyRows: .onDemand)
        if case .trapped(let trap) = session.outcome {
            #expect(trap.cause == .tooManyLazyRows, "\(trap)")
        } else {
            Issue.record("a \(rows)-row List did not stop")
        }
        _ = session.close()
        return
    }
    guard let live = LiveProgram(compiled, showsNavigationBars: false) else {
        Issue.record("a \(rows)-row List did not render")
        return
    }
    let gap = await longestGap(of: live, for: .seconds(4))
    #expect(live.session.failure == nil)
    #expect(gap < .milliseconds(400), "a \(rows)-row List jumping between its ends held the main thread for \(gap)")
    live.closeWindow()
    _ = await live.finish()
}
