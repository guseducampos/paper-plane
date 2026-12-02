@testable import Engine
import EngineBytecode
import EngineVM
import Foundation
import Testing

private func program(_ source: String) throws -> CompiledProgram {
    guard case .compiled(let compiled) = compileProgram(source: source) else {
        Issue.record("rejected: \(runProgram(source: source).outcome)")
        throw CancellationError()
    }
    return compiled
}

private func strings(in node: ViewNode) -> [String] {
    var found: [String] = []
    func visit(_ node: ViewNode) {
        for argument in node.arguments {
            switch argument {
            case .string(let text)?: found.append(text)
            case .view(let child)?: visit(child)
            case .views(let children)?: children.forEach(visit)
            default: break
            }
        }
    }
    visit(node)
    return found
}

private func actions(in node: ViewNode) -> [Int] {
    var found: [Int] = []
    func visit(_ node: ViewNode) {
        for argument in node.arguments {
            switch argument {
            case .action(let id)?: found.append(id)
            case .view(let child)?: visit(child)
            case .views(let children)?: children.forEach(visit)
            default: break
            }
        }
    }
    visit(node)
    return found
}

private func shown(_ prefix: String, in node: ViewNode) -> [Int]? {
    if case .string(let first)? = node.arguments.first, first == prefix {
        return node.arguments.dropFirst().compactMap { argument in
            if case .int(let value)? = argument { return value }
            return nil
        }
    }
    for argument in node.arguments {
        switch argument {
        case .view(let child)?:
            if let found = shown(prefix, in: child) { return found }
        case .views(let children)?:
            for child in children {
                if let found = shown(prefix, in: child) { return found }
            }
        default: break
        }
    }
    return nil
}

private func lazyRows(in node: ViewNode) -> ViewNode? {
    if node.api == lazyRowsViewAPI { return node }
    for argument in node.arguments {
        switch argument {
        case .view(let child)?:
            if let found = lazyRows(in: child) { return found }
        case .views(let children)?:
            for child in children {
                if let found = lazyRows(in: child) { return found }
            }
        default: break
        }
    }
    return nil
}

private extension ProgramSession {
    var tree: ViewNode? {
        if case .rendered(let node) = outcome { return node }
        return nil
    }

    var buttons: [Int] {
        tree.map(actions) ?? []
    }
}

private let threeButtons = """
import SwiftUI

struct ContentView: View {
    @State private var count = 0
    @State private var values: [Int] = []

    var body: some View {
        VStack {
            Text("count \\(count)")
            Button("Plain") { count += 1 }
            Button("Animated") { withAnimation(.linear(duration: 0.2)) { count += 1 } }
            Button("Break") {
                print("breaks")
                count = values[3]
            }
        }
    }
}
"""

private let heavyRenderProgram = """
import SwiftUI

struct ContentView: View {
    @State private var heavy = false

    var body: some View {
        VStack {
            Button("Heavy") { heavy = true }
            Text("total \\(total)")
        }
    }

    private var total: Int {
        guard heavy else { return 0 }
        var sum = 0
        for index in 0..<3_000_000 {
            sum = (sum + index) % 1_000_003
        }
        return sum
    }
}
"""

extension OneAtATimeOnTheMainActor {
    @MainActor
    @Suite(.serialized, .timeLimit(.minutes(2)))
    struct UpdateRenderTests {
        @Test func aSessionWithoutAWindowStillRendersAfterEachBatch() async throws {
            let session = ProgramSession(try program(threeButtons))
            let plain = try #require(session.buttons.first)
            let renders = session.rootViewRenders
            _ = await session.handle([.action(plain)])
            #expect(session.rootViewRenders == renders + 1)
            #expect(!session.hasPendingUpdate)
            #expect(session.tree.flatMap { shown("count ", in: $0) } == [1])
            _ = await session.handle([.action(plain)])
            #expect(session.rootViewRenders == renders + 2)
            #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
        }

        @Test func batchesOfOneUpdateRenderOnceWhenTheUpdateIsRendered() async throws {
            let session = ProgramSession(try program(threeButtons))
            let plain = try #require(session.buttons.first)
            let renders = session.rootViewRenders
            let before = try #require(session.tree)
            for _ in 0..<3 {
                #expect(await session.run([.unattendedAction(plain)]) == .changed(groups: [.plain]))
            }
            #expect(session.rootViewRenders == renders)
            #expect(session.hasPendingUpdate)
            #expect(session.tree == before)
            guard case .rendered(let rendered) = session.renderUpdateInPlace() else {
                Issue.record("the update did not render in place")
                return
            }
            #expect(session.rootViewRenders == renders + 1)
            #expect(!session.hasPendingUpdate)
            #expect(rendered.publication.steps.isEmpty)
            #expect(rendered.node == session.tree)
            #expect(shown("count ", in: rendered.node) == [3])
            #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
        }

        @Test func animationGroupsSpanTheBatchesOfOneUpdate() async throws {
            let session = ProgramSession(try program(threeButtons))
            let buttons = session.buttons
            let plain = try #require(buttons.first)
            let animated = buttons[1]
            #expect(await session.run([.unattendedAction(plain)]) == .changed(groups: [.plain]))
            guard case .changed(let groups) = await session.run([.unattendedAction(animated)]) else {
                Issue.record("the animated batch changed nothing")
                return
            }
            #expect(groups.count == 2)
            #expect(groups.first == .plain)
            #expect(await session.run([.unattendedAction(animated)]) == .changed(groups: groups))
            guard case .changed(let three) = await session.run([.unattendedAction(plain)]) else {
                Issue.record("the last batch changed nothing")
                return
            }
            #expect(three == groups + [.plain])
            guard case .rendered(let rendered) = await session.renderUpdate() else {
                Issue.record("the update did not render")
                return
            }
            #expect(rendered.transactions == three)
            #expect(rendered.trees.map { shown("count ", in: $0) } == [[1], [3], [4]])
            #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
        }

        @Test func aTrapPartWayThroughAnUpdateStopsTheRestOfIt() async throws {
            let session = ProgramSession(try program(threeButtons))
            let buttons = session.buttons
            #expect(await session.run([.unattendedAction(buttons[0])]) == .changed(groups: [.plain]))
            #expect(await session.run([.unattendedAction(buttons[2])]) == .stopped)
            #expect(await session.run([.unattendedAction(buttons[0])]) == .stopped)
            #expect(!session.hasPendingUpdate)
            #expect(session.failure?.reason == .indexOutOfRange)
            guard case .stopped = session.renderUpdateInPlace() else {
                Issue.record("a stopped program rendered")
                return
            }
            #expect(session.takeOutput() == "breaks\n")
            _ = session.close()
        }

        @Test func aSynchronousActionRendersAnOpenUpdateFirst() async throws {
            let session = ProgramSession(try program(threeButtons))
            let plain = try #require(session.buttons.first)
            #expect(await session.run([.unattendedAction(plain)]) == .changed(groups: [.plain]))
            let renders = session.rootViewRenders
            session.perform(action: plain)
            #expect(session.rootViewRenders == renders + 2)
            #expect(!session.hasPendingUpdate)
            #expect(session.tree.flatMap { shown("count ", in: $0) } == [2])
            #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
        }

        @Test func aRenderPastItsPlaceInThePassFinishesInSlicesAndDefersRows() async throws {
            let source = """
            import SwiftUI

            struct ContentView: View {
                @State private var heavy = false

                var body: some View {
                    VStack {
                        Button("Heavy") { heavy = true }
                        Text("total \\(total)")
                        ScrollView {
                            LazyVStack {
                                ForEach(0..<1000, id: \\.self) { number in
                                    Text(verbatim: "Row \\(number)")
                                }
                            }
                        }
                    }
                }

                private var total: Int {
                    guard heavy else { return 0 }
                    var sum = 0
                    for index in 0..<3_000_000 {
                        sum = (sum + index) % 1_000_003
                    }
                    return sum
                }
            }
            """
            let session = ProgramSession(try program(source), lazyRows: .onDemand)
            let heavy = try #require(session.buttons.first)
            let site = try #require(session.tree.flatMap(lazyRows).flatMap { $0.int(3) })
            #expect(await session.run([.action(heavy)]) == .changed(groups: [.plain]))
            guard case .paused = session.renderUpdateInPlace() else {
                Issue.record("the heavy render finished in place")
                return
            }
            #expect(session.hasPendingUpdate)
            let generation = session.leaseLazyRow(site: site, key: .number(3), index: 3)
            guard case .deferredUntilTheBatchEnds = session.buildLazyRow(LazyRowRequest(site: site, index: 3, key: .number(3), generation: generation)) else {
                Issue.record("a row was built while the render was paused")
                return
            }
            guard case .rendered(let rendered) = await session.renderUpdate() else {
                Issue.record("the paused render did not finish")
                return
            }
            #expect(!strings(in: rendered.node).isEmpty)
            #expect(!session.hasPendingUpdate)
            #expect(await session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
        }

        @Test func aRenderFinishedInPlaceDuringItsRestCompletesOnce() async throws {
            let session = ProgramSession(try program(heavyRenderProgram))
            let heavy = try #require(session.buttons.first)
            #expect(await session.run([.action(heavy)]) == .changed(groups: [.plain]))
            let batches = session.lazyRowLedger.completedBatches
            let driven = Task { await session.renderUpdate() }
            while !session.isHandlingABatch {
                await Task.yield()
            }
            var inPlace = session.renderUpdateInPlace()
            while case .paused = inPlace {
                inPlace = session.renderUpdateInPlace()
            }
            guard case .rendered = inPlace else {
                Issue.record("the render did not finish in place: \(inPlace)")
                return
            }
            guard case .nothingPending = await driven.value else {
                Issue.record("the driven render completed the update a second time")
                return
            }
            #expect(session.lazyRowLedger.completedBatches == batches + 1)
            #expect(!session.isHandlingABatch)
            #expect(!session.hasPendingUpdate)
            #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
        }

        @Test func aBatchSentWhileARenderIsPausedIsRefusedAsBusy() async throws {
            let session = ProgramSession(try program(heavyRenderProgram))
            let heavy = try #require(session.buttons.first)
            #expect(await session.run([.action(heavy)]) == .changed(groups: [.plain]))
            guard case .paused = session.renderUpdateInPlace() else {
                Issue.record("the heavy render finished in place")
                return
            }
            let renders = session.rootViewRenders
            #expect(await session.run([.action(heavy)]) == .busy)
            #expect(session.rootViewRenders == renders)
            guard case .rendered = await session.renderUpdate() else {
                Issue.record("the paused render did not finish")
                return
            }
            #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
        }

        @Test func closingDuringARenderNobodyFinishesLeavesNothing() async throws {
            let source = """
            import SwiftUI

            struct ContentView: View {
                @State private var heavy = false

                var body: some View {
                    VStack {
                        Button("Heavy") { heavy = true }
                        Text("total \\(total)")
                    }
                }

                private var total: Int {
                    guard heavy else { return 0 }
                    var sum = 0
                    for index in 0..<3_000_000 {
                        sum = (sum + index) % 1_000_003
                    }
                    return sum
                }
            }
            """
            let session = ProgramSession(try program(source))
            let heavy = try #require(session.buttons.first)
            #expect(await session.run([.action(heavy)]) == .changed(groups: [.plain]))
            guard case .paused = session.renderUpdateInPlace() else {
                Issue.record("the heavy render finished in place")
                return
            }
            #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
            #expect(!session.isHandlingABatch)
        }

        @Test func aRowBuiltBetweenAnActionAndItsRenderJoinsTheLiveTables() async throws {
            let source = """
            import SwiftUI

            struct ContentView: View {
                @State private var stage = 0
                @State private var taps = 0

                var body: some View {
                    VStack {
                        Button("Advance") { stage += 1 }
                        Text("taps \\(taps)")
                        ScrollView {
                            LazyVStack {
                                ForEach(0..<1000, id: \\.self) { number in
                                    Button("Row \\(number) stage \\(stage)") { taps += number }
                                }
                            }
                        }
                    }
                }
            }
            """
            let session = ProgramSession(try program(source), lazyRows: .onDemand)
            session.lazyRowTurnLimits = .stepsOnly
            let advance = try #require(session.buttons.first)
            let site = try #require(session.tree.flatMap(lazyRows).flatMap { $0.int(3) })
            #expect(await session.run([.unattendedAction(advance)]) == .changed(groups: [.plain]))
            let generation = session.leaseLazyRow(site: site, key: .number(7), index: 7)
            guard case .built(let row) = session.buildLazyRow(LazyRowRequest(site: site, index: 7, key: .number(7), generation: generation)) else {
                Issue.record("the row was not built between the action and the render")
                return
            }
            #expect(shown("Row ", in: row) == [7, 1])
            let rowAction = try #require(actions(in: row).first)
            guard case .rendered(let rendered) = session.renderUpdateInPlace() else {
                Issue.record("the update did not render")
                return
            }
            let renderedRow = try #require(lazyRows(in: rendered.node)?.views(5).first)
            #expect(shown("Row ", in: renderedRow) == [7, 1])
            #expect(actions(in: renderedRow).first == rowAction)
            _ = await session.handle([.action(rowAction)])
            #expect(session.tree.flatMap { shown("taps ", in: $0) } == [7])
            #expect(await session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
        }

        @Test("A binding write of the value already held changes nothing and opens no update")
        func aWriteOfTheHeldValueChangesNothing() async throws {
            let session = ProgramSession(try program(heldValues))
            let renders = session.rootViewRenders
            for held in [ProgramEvent.write(0, .string("\u{e9}")), .write(1, .bool(false)), .write(2, .double(0)), .write(3, .int(3))] {
                #expect(await session.run([held]) == .unchanged, "\(held)")
                #expect(!session.hasPendingUpdate)
            }
            #expect(session.rootViewRenders == renders)
            #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
        }

        @Test("A written value that differs from the held one, even one that compares equal to it, is still written", arguments: [
            ProgramEvent.write(0, .string("e\u{301}")), .write(1, .bool(true)), .write(2, .double(-0.0)), .write(3, .int(4)),
        ])
        func aValueThatOnlyComparesEqualIsWritten(event: ProgramEvent) async throws {
            let session = ProgramSession(try program(heldValues))
            #expect(await session.run([event]) == .changed(groups: [.plain]))
            #expect(session.hasPendingUpdate)
            guard case .rendered = session.renderUpdateInPlace(), case .write(let binding, let value) = event, let tree = session.tree else {
                Issue.record("the update did not render in place")
                return
            }
            let shown = tree.boundValue(binding).map { Array("\($0)".utf8) }
            #expect(shown == Array("\(value)".utf8))
            #expect(await session.run([event]) == .unchanged)
            #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
        }
    }
}

private let heldValues = """
import SwiftUI

struct ContentView: View {
    @State private var name = "\u{e9}"
    @State private var isOn = false
    @State private var level = 0.0
    @State private var count = 3

    var body: some View {
        VStack {
            TextField("Name", text: $name)
            Toggle("On", isOn: $isOn)
            Slider(value: $level, in: -1...1)
            Stepper("Count", value: $count, in: 0...10)
        }
    }
}
"""
