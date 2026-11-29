import Engine
import EngineHarness
@testable import EngineSwiftUI
import EngineVM
import Foundation
import Testing

private func tree(_ label: String) -> ViewNode {
    ViewNode(api: 1, arguments: [.string(label)])
}

@MainActor
private final class ScriptedUpdates {
    var runs: [BatchRun] = []
    var inPlace: [UpdateRender] = []
    var outside: [UpdateRender] = []
    var duringRun: (() -> Void)?
    var duringRender: (() -> Void)?

    var updates: ProgramUpdates {
        ProgramUpdates(
            run: { [weak self] _ in self?.nextRun() ?? .unchanged },
            renderInPlace: { [weak self] in self?.nextInPlace() ?? .nothingPending },
            render: { [weak self] in self?.nextOutside() ?? .nothingPending }
        )
    }

    private func nextRun() -> BatchRun {
        duringRun?()
        duringRun = nil
        return runs.isEmpty ? .changed(groups: [.plain]) : runs.removeFirst()
    }

    private func nextInPlace() -> UpdateRender {
        inPlace.isEmpty ? .nothingPending : inPlace.removeFirst()
    }

    private func nextOutside() -> UpdateRender {
        duringRender?()
        duringRender = nil
        return outside.isEmpty ? .nothingPending : outside.removeFirst()
    }
}

private func rendered(_ node: ViewNode) -> UpdateRender {
    .rendered(RenderedUpdate(publication: .plain, node: node))
}

@MainActor
private func settle(_ model: ProgramModel) async {
    for _ in 0..<50 where !model.isIdle {
        await Task.yield()
    }
}

@MainActor
private final class ShownTrees {
    let display = TreeDisplay()
    var trees: [DisplayedTree] = []

    init(_ model: ProgramModel) {
        display.show = { [weak self] tree in self?.trees.append(tree) }
        model.attach(display)
    }

    var keys: [UpdateKey] {
        trees.compactMap(\.update)
    }
}

@MainActor
@Suite(.serialized)
struct UpdateKeyTests {
    @Test func aKeyOfAnOlderUpdateNeverShowsATreeOlderThanTheOneShown() async throws {
        let script = ScriptedUpdates()
        let model = ProgramModel(node: tree("first"), updates: script.updates)
        let shown = ShownTrees(model)
        script.inPlace = [rendered(tree("second"))]
        model.performUnattended(1)
        await settle(model)
        let firstKey = try #require(shown.trees.last)
        let firstUpdate = try #require(firstKey.update)
        #expect(model.node(for: firstKey, key: firstUpdate) == tree("second"))
        script.outside = [rendered(tree("third"))]
        model.perform(2)
        await settle(model)
        #expect(model.node == tree("third"))
        #expect(model.node(for: firstKey, key: firstUpdate) == tree("third"), "a key of an update shown before returned the tree from before it")
        let olderAttempt = UpdateKey(serial: firstUpdate.serial, attempt: firstUpdate.attempt + 3, group: 0)
        #expect(model.node(for: firstKey, key: olderAttempt) == tree("third"))
    }

    @Test func aRenderThatFindsNothingPendingLeavesTheProgramsTasksRunning() async throws {
        let script = ScriptedUpdates()
        let model = ProgramModel(node: tree("first"), updates: script.updates)
        script.outside = [.nothingPending]
        let task = Task { await model.runTask(5) }
        await settle(model)
        for _ in 0..<20 {
            await Task.yield()
        }
        #expect(model.hasLiveTasks, "a render that found nothing pending finished the program's tasks")
        task.cancel()
        model.finishAllTasks()
        await task.value
    }

    @Test func anUpdateAfterAStoppedOneRequestsItsPassAtOnce() async throws {
        let script = ScriptedUpdates()
        let model = ProgramModel(node: tree("first"), updates: script.updates)
        let shown = ShownTrees(model)
        model.performUnattended(1)
        await settle(model)
        let pending = try #require(shown.trees.last)
        let key = try #require(pending.update)
        script.duringRun = { _ = model.node(for: pending, key: key) }
        script.runs = [.stopped]
        model.performUnattended(2)
        await settle(model)
        let before = shown.keys.count
        script.runs = [.changed(groups: [.plain])]
        model.performUnattended(3)
        await settle(model)
        #expect(shown.keys.count == before + 1)
        #expect(shown.keys.last?.attempt == 0, "the pass refused during the stopped update kept the next update from requesting its own")
    }

    @Test func aPassRefusedDuringARenderOutsideAPassDoesNotHoldBackTheNextUpdate() async throws {
        let script = ScriptedUpdates()
        let model = ProgramModel(node: tree("first"), updates: script.updates)
        let shown = ShownTrees(model)
        model.performUnattended(1)
        await settle(model)
        let pending = try #require(shown.trees.last)
        let key = try #require(pending.update)
        script.inPlace = [.paused]
        script.duringRender = { _ = model.node(for: pending, key: key) }
        script.outside = [rendered(tree("second"))]
        _ = model.node(for: pending, key: key)
        await settle(model)
        #expect(model.node == tree("second"))
        let before = shown.keys.count
        let outsideBefore = model.updatesRenderedOutsideAPass
        script.outside = [rendered(tree("third"))]
        script.duringRun = { model.deliver(.resumeTask(9)) }
        model.performUnattended(2)
        await settle(model)
        #expect(shown.keys.count == before + 1)
        #expect(shown.keys.last?.attempt == 0, "a pass refused during the last render outside a pass held back the next update's pass")
        #expect(model.updatesRenderedOutsideAPass == outsideBefore, "the next update rendered outside a pass before a task resumed")
    }

    @Test func anUnchangedRenderOutsideAPassStillShowsTheFinalTree() async throws {
        let script = ScriptedUpdates()
        let model = ProgramModel(node: tree("first"), updates: script.updates)
        let shown = ShownTrees(model)
        let middle = tree("middle")
        let final = tree("final")
        script.runs = [.changed(groups: [.plain, .animation(nil)])]
        script.inPlace = [.rendered(RenderedUpdate(publication: Publication(steps: [PublishStep(node: middle, transaction: .plain)], transaction: .animation(nil)), node: final))]
        model.performUnattended(1)
        await settle(model)
        let firstGroup = try #require(shown.trees.first { $0.update?.group == 0 })
        #expect(model.node(for: firstGroup, key: try #require(firstGroup.update)) == middle)
        script.runs = [.changed(groups: [.plain]), .unchanged]
        script.outside = [rendered(final)]
        model.performUnattended(2)
        await settle(model)
        model.perform(3)
        await settle(model)
        let last = try #require(shown.trees.last)
        let shownNow = last.update.map { model.node(for: last, key: $0) } ?? last.node
        #expect(shownNow == final, "the display stayed on an earlier group's tree")
    }
}

private let rowsMarkedWhenSeenProgram = """
import SwiftUI

struct ContentView: View {
    @State private var seen: Set<Int> = []

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                ForEach(0..<5000, id: \\.self) { number in
                    Text(verbatim: seen.contains(number) ? "Row \\(number) seen" : "Row \\(number)")
                        .frame(height: 30)
                        .onAppear { seen.insert(number) }
                }
            }
        }
        .frame(width: 300, height: 400)
    }
}
"""

@MainActor
func checkRowRevisionsStayNearTheLiveLeases() async throws {
    guard case .compiled(let compiled) = compileProgram(source: rowsMarkedWhenSeenProgram) else {
        Issue.record("program was rejected")
        return
    }
    let live = try #require(LiveProgram(compiled, showsNavigationBars: false))
    #expect(await live.waitUntilIdle())
    var most = 0
    for step in 1...40 {
        #expect(live.perform(.scroll(to: Double(step) * 600)))
        #expect(await live.waitUntilIdle())
        most = max(most, live.model.lazyDeliveries.rowRevisions.entryCount)
    }
    let leased = live.session.leasedLazyRowCount
    #expect(most > 0)
    #expect(live.model.lazyDeliveries.rowRevisions.entryCount <= leased, "the row revision table holds \(live.model.lazyDeliveries.rowRevisions.entryCount) entries for \(leased) leased rows")
    live.closeWindow()
    _ = await live.finish()
}
