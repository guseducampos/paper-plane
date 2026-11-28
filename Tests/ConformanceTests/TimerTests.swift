import Engine
import EngineBytecode
import EngineHarness
import EngineVM
import Foundation
import Testing

@MainActor
private final class TimerHarness {
    let session: ProgramSession
    let clock = ManualClock()
    var events: [ProgramEvent] = []

    init?(_ source: String, stepQuantum: Int = .max, eventSteps: Int = defaultEventSteps) {
        guard case .compiled(let compiled) = compileProgram(source: source) else { return nil }
        session = ProgramSession(compiled, stepQuantum: stepQuantum, eventSteps: eventSteps)
        session.clock = clock
        session.taskReady = { [unowned self] event in events.append(event) }
    }

    func start() async {
        session.startPendingTasks()
        await deliver()
    }

    var node: ViewNode? {
        if case .rendered(let node) = session.outcome { return node }
        return nil
    }

    var failure: TrapReason? {
        session.failure?.reason
    }

    func deliver() async {
        var rounds = 0
        while !events.isEmpty, rounds < 100_000 {
            rounds += 1
            let batch = events
            events = []
            _ = await session.handle(batch)
        }
    }

    func advance(_ delay: Duration) async {
        let target = clock.now + delay
        while let next = clock.nextDeadline, next <= target {
            clock.advance(by: next - clock.now)
            await deliver()
        }
        clock.advance(by: target - clock.now)
        await deliver()
    }

    func press(_ label: String) async {
        guard let node, let action = timerTestAction(labeled: label, in: node) else {
            Issue.record("no button \(label)")
            return
        }
        _ = await session.handle([.action(action)])
        await deliver()
    }

    var output: String {
        session.takeOutput()
    }
}

private func timerTestAction(labeled label: String, in root: ViewNode) -> Int? {
    var result: Int?
    func visit(_ node: ViewNode) {
        guard result == nil else { return }
        let labels = node.arguments.compactMap { argument -> String? in
            if case .string(let text)? = argument { return text }
            return nil
        }
        if labels.contains(label), let id = node.arguments.compactMap({ argument -> Int? in
            if case .action(let id)? = argument { return id }
            return nil
        }).first {
            result = id
            return
        }
        for argument in node.arguments {
            switch argument {
            case .view(let child)?: visit(child)
            case .views(let children)?: children.forEach(visit)
            default: continue
            }
        }
    }
    visit(root)
    return result
}

private let secondsProgram = """
import SwiftUI

struct ContentView: View {
    @State private var seconds = 0
    let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        VStack {
            Text("Seconds \\(seconds)")
            Button("Bump") { print("bump at \\(seconds)") }
        }
        .padding()
        .onReceive(timer) { date in
            seconds += 1
            print("tick \\(seconds) at \\(date.timeIntervalSince1970 - 1_700_000_000)")
        }
    }
}
"""

private let countdownProgram = """
import SwiftUI

struct ContentView: View {
    @State private var remaining = 3
    let timer = Timer.publish(every: 0.5, on: .main, in: .common).autoconnect()

    var body: some View {
        Text("Remaining \\(remaining)")
            .onReceive(timer) { _ in
                remaining -= 1
                print("remaining \\(remaining)")
                if remaining == 0 {
                    timer.upstream.connect().cancel()
                    print("stopped")
                }
            }
    }
}
"""

private let busyTickProgram = """
import SwiftUI

struct ContentView: View {
    @State private var total = 0
    let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        Text("Total \\(total)")
            .onReceive(timer) { _ in
                var sum = 0
                for value in 0..<50 {
                    sum += value
                }
                total += sum
                print("total \\(total)")
            }
    }
}
"""

private let taskAndTimerProgram = """
import SwiftUI

struct ContentView: View {
    @State private var log: [String] = []
    @State private var showsSheet = false
    let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
    let fast = Timer.publish(every: 0.75, on: .main, in: .common).autoconnect()

    var body: some View {
        VStack {
            Button("Open") { showsSheet = true }
            Text("Entries \\(log.count)")
        }
        .sheet(isPresented: $showsSheet) {
            Text("Sheet")
        }
        .task {
            for step in 1...4 {
                try? await Task.sleep(for: .milliseconds(400))
                print("task \\(step)")
            }
        }
        .onReceive(timer) { _ in print("timer") }
        .onReceive(fast) { _ in print("fast") }
    }
}
"""

private let floodProgram = """
import SwiftUI

struct ContentView: View {
    @State private var ticks = 0
    let a = Timer.publish(every: 0.01, on: .main, in: .common).autoconnect()
    let b = Timer.publish(every: 0.01, on: .main, in: .common).autoconnect()
    let c = Timer.publish(every: 0.01, on: .main, in: .common).autoconnect()

    var body: some View {
        VStack {
            Text("Ticks \\(ticks)")
                .onReceive(a) { _ in ticks += 1 }
            Text("B")
                .onReceive(b) { _ in ticks += 1 }
        }
        .onReceive(c) { _ in ticks += 1 }
    }
}
"""

private let fastProgram = """
import SwiftUI

struct ContentView: View {
    @State private var ticks = 0
    let timer = Timer.publish(every: 0.01, on: .main, in: .common).autoconnect()

    var body: some View {
        Text("Ticks \\(ticks)")
            .onReceive(timer) { _ in
                ticks += 1
                if ticks == 500 { print("500 ticks") }
            }
    }
}
"""

private let endlessProgram = """
import SwiftUI

struct ContentView: View {
    @State private var spins = 0
    let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        Text("Spins \\(spins)")
            .onReceive(timer) { _ in
                while true {
                    spins += 1
                }
            }
    }
}
"""

private let trappingTickProgram = """
import SwiftUI

struct ContentView: View {
    @State private var values = [1, 2]
    @State private var index = 0
    let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        Text("Index \\(index)")
            .onReceive(timer) { _ in
                print("value \\(values[index])")
                index += 1
            }
    }
}
"""

private let longActionProgram = """
import SwiftUI

struct ContentView: View {
    @State private var ticks = 0
    @State private var total = 0
    let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        VStack {
            Text("Ticks \\(ticks) total \\(total)")
            Button("Work") {
                var sum = 0
                for value in 0..<3_000_000 {
                    sum += value % 7
                }
                total = sum
                print("worked at \\(ticks)")
            }
        }
        .onReceive(timer) { date in
            ticks += 1
            print("tick \\(ticks) at \\(date.timeIntervalSince1970 - 1_700_000_000)")
        }
    }
}
"""

private let stoppableProgram = """
import SwiftUI

struct ContentView: View {
    @State private var ticks = 0
    @State private var presses = 0
    let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        VStack {
            Text("Ticks \\(ticks)")
                .onReceive(timer) { _ in
                    ticks += 1
                    print("tick \\(ticks)")
                }
            Button("Stop") {
                timer.upstream.connect().cancel()
                print("stopped at \\(ticks)")
            }
            Button("Press") { presses += 1 }
        }
    }
}
"""

private let cancellingNeighbourProgram = """
import SwiftUI

struct ContentView: View {
    let first = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
    let second = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        Text("Two")
            .onReceive(first) { _ in
                print("first")
                second.upstream.connect().cancel()
            }
            .onReceive(second) { _ in print("second") }
    }
}
"""

private let trappingRebuildProgram = """
import SwiftUI

struct ContentView: View {
    @State private var ticks = 0
    let names = ["zero"]
    let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
    let slow = Timer.publish(every: 60, on: .main, in: .common).autoconnect()

    var body: some View {
        Text(names[ticks])
            .onReceive(timer) { _ in ticks += 1 }
            .onReceive(slow) { _ in print("slow") }
    }
}
"""

let acceptedTimerPrograms = [stoppableProgram, cancellingNeighbourProgram, trappingRebuildProgram, longActionProgram, secondsProgram, countdownProgram, busyTickProgram, taskAndTimerProgram, floodProgram, fastProgram, endlessProgram, trappingTickProgram]

@Suite("Timers")
struct TimerTests {
    @MainActor
    @Test("A ContentView timer ticks once per interval on the host clock, only after the host starts the program, with the clock's date")
    func aTimerTicksOncePerInterval() async throws {
        let harness = try #require(TimerHarness(secondsProgram))
        #expect(harness.clock.scheduledCount == 0)
        await harness.advance(.seconds(3))
        #expect(harness.output == "")
        await harness.start()
        #expect(harness.clock.scheduledCount == 1)
        await harness.advance(.milliseconds(999))
        #expect(harness.output == "")
        await harness.advance(.milliseconds(1))
        #expect(harness.output == "tick 1 at 4.0\n")
        await harness.advance(.seconds(2))
        #expect(harness.output == "tick 2 at 5.0\ntick 3 at 6.0\n")
        #expect(harness.clock.scheduledCount == 1)
        #expect(harness.session.liveTaskCount == 1)
    }

    @MainActor
    @Test("A timer keeps its phase when ContentView's body runs between ticks, as SwiftUI keeps the root view's subscription")
    func aTimerKeepsItsPhaseAcrossRebuilds() async throws {
        let harness = try #require(TimerHarness(secondsProgram))
        await harness.start()
        await harness.advance(.milliseconds(500))
        await harness.press("Bump")
        await harness.advance(.milliseconds(500))
        await harness.press("Bump")
        await harness.advance(.milliseconds(700))
        #expect(harness.output == "bump at 0\ntick 1 at 1.0\nbump at 1\n")
        await harness.advance(.milliseconds(300))
        #expect(harness.output == "tick 2 at 2.0\n")
    }

    @MainActor
    @Test("A timer whose ticks are late fires once and keeps its schedule, as a run loop timer does")
    func aLateTimerFiresOnceAndKeepsItsSchedule() async throws {
        let harness = try #require(TimerHarness(secondsProgram))
        await harness.start()
        harness.clock.advance(by: .milliseconds(3500))
        #expect(harness.events == [.timerTick(key: 0)])
        await harness.deliver()
        #expect(harness.output == "tick 1 at 3.5\n")
        await harness.advance(.milliseconds(499))
        #expect(harness.output == "")
        await harness.advance(.milliseconds(1))
        #expect(harness.output == "tick 2 at 4.0\n")
    }

    @MainActor
    @Test("timer.upstream.connect().cancel() stops every later tick and leaves no wake")
    func cancellingStopsTheTimer() async throws {
        let harness = try #require(TimerHarness(countdownProgram))
        await harness.start()
        await harness.advance(.seconds(5))
        #expect(harness.output == "remaining 2\nremaining 1\nremaining 0\nstopped\n")
        #expect(harness.clock.scheduledCount == 0)
        #expect(harness.session.liveTaskCount == 0)
    }

    @MainActor
    @Test("A tick's closure gives the same result when it pauses after every step or every third step", arguments: [1, 3, Int.max])
    func aTickPausedInsideItsClosureGivesTheSameResult(quantum: Int) async throws {
        let harness = try #require(TimerHarness(busyTickProgram, stepQuantum: quantum))
        await harness.start()
        await harness.advance(.seconds(2))
        #expect(harness.output == "total 1225\ntotal 2450\n")
    }

    @MainActor
    @Test("Ticks interleave with a sleeping task in deadline order and keep coming while a sheet is presented")
    func ticksInterleaveWithTasksAndSheets() async throws {
        let harness = try #require(TimerHarness(taskAndTimerProgram))
        await harness.start()
        let node = try #require(harness.node)
        let task = try #require(taskModifierAction(in: node))
        _ = await harness.session.handle([.startTask(action: task, token: 1)])
        await harness.deliver()
        await harness.advance(.milliseconds(1600))
        #expect(harness.output == "task 1\nfast\ntask 2\ntimer\ntask 3\nfast\ntask 4\n")
        await harness.press("Open")
        await harness.advance(.milliseconds(1400))
        #expect(harness.output == "timer\nfast\ntimer\nfast\n")
    }

    @MainActor
    @Test("A tick queued in the same batch as an action runs after it, and a second tick for the same timer in that batch is dropped")
    func aTickInTheSameBatchAsAnActionRunsAfterIt() async throws {
        let harness = try #require(TimerHarness(secondsProgram))
        await harness.start()
        let node = try #require(harness.node)
        let bump = try #require(timerTestAction(labeled: "Bump", in: node))
        harness.clock.advance(by: .seconds(1))
        #expect(harness.events == [.timerTick(key: 0)])
        let tick = harness.events
        harness.events = []
        _ = await harness.session.handle([.action(bump)] + tick + [.timerTick(key: 0)])
        #expect(harness.output == "bump at 0\ntick 1 at 1.0\n")
    }

    @MainActor
    @Test("A long sliced action that runs past several due ticks is followed by one late tick, and the next keeps the timer's phase")
    func aLongActionIsFollowedByOneLateTick() async throws {
        let harness = try #require(TimerHarness(longActionProgram))
        await harness.start()
        let node = try #require(harness.node)
        let work = try #require(timerTestAction(labeled: "Work", in: node))
        let session = harness.session
        let finished = ActionEnd()
        let running = Task { @MainActor in
            _ = await session.handle([.action(work)])
            finished.hasEnded = true
        }
        var advancedDuringTheAction = 0
        while advancedDuringTheAction < 4 {
            try await Task.sleep(for: .milliseconds(1))
            guard !finished.hasEnded else { break }
            harness.clock.advance(by: .milliseconds(1000))
            advancedDuringTheAction += 1
        }
        await running.value
        #expect(advancedDuringTheAction == 4, "the action ended before the clock passed four ticks")
        #expect(harness.events == [.timerTick(key: 0)])
        await harness.deliver()
        #expect(harness.output == "worked at 0\ntick 1 at 4.0\n")
        await harness.advance(.milliseconds(999))
        #expect(harness.output == "")
        await harness.advance(.milliseconds(1))
        #expect(harness.output == "tick 2 at 5.0\n")
    }

    @MainActor
    @Test("A tick queued in the same batch as cancel() does not run, and the timer never starts again when the tree is rebuilt")
    func aTickQueuedBehindCancelDoesNotRun() async throws {
        let harness = try #require(TimerHarness(stoppableProgram))
        await harness.start()
        let node = try #require(harness.node)
        let stop = try #require(timerTestAction(labeled: "Stop", in: node))
        harness.clock.advance(by: .seconds(1))
        #expect(harness.events == [.timerTick(key: 0)])
        harness.events = []
        _ = await harness.session.handle([.action(stop), .timerTick(key: 0)])
        #expect(harness.output == "stopped at 0\n")
        await harness.press("Press")
        await harness.advance(.seconds(3))
        #expect(harness.output == "")
        #expect(harness.clock.scheduledCount == 0)
        #expect(harness.session.liveTaskCount == 0)
    }

    @MainActor
    @Test("Of two timers due at the same instant, a tick that cancels the other keeps the other from running")
    func aTickThatCancelsAnotherDueTimerKeepsItFromRunning() async throws {
        let harness = try #require(TimerHarness(cancellingNeighbourProgram))
        await harness.start()
        await harness.advance(.seconds(3))
        #expect(harness.output == "first\nfirst\nfirst\n")
    }

    @MainActor
    @Test("A trap while the screen is rebuilt after a tick leaves no timer wake")
    func aTrapWhileRebuildingLeavesNoWake() async throws {
        let harness = try #require(TimerHarness(trappingRebuildProgram))
        await harness.start()
        await harness.advance(.seconds(2))
        #expect(harness.failure == .indexOutOfRange)
        #expect(harness.clock.scheduledCount == 0)
    }

    @MainActor
    @Test("The onReceive closure is not counted as a control a person can press")
    func theReceiverClosureIsNotAControl() throws {
        let harness = try #require(TimerHarness(stoppableProgram))
        let node = try #require(harness.node)
        let stop = try #require(timerTestAction(labeled: "Stop", in: node))
        #expect(EngineControls.actionID(at: 0, in: node) == stop)
    }

    @MainActor
    @Test("A trap in a tick stops the program and its timer, and a closed session schedules no more ticks")
    func aTrapOrCloseStopsTheTimer() async throws {
        let harness = try #require(TimerHarness(trappingTickProgram))
        await harness.start()
        await harness.advance(.seconds(5))
        #expect(harness.output == "value 1\nvalue 2\n")
        #expect(harness.failure == .indexOutOfRange)
        #expect(harness.clock.scheduledCount == 0)
        let open = try #require(TimerHarness(secondsProgram))
        await open.start()
        #expect(open.clock.scheduledCount == 1)
        _ = open.session.close()
        #expect(open.clock.scheduledCount == 0)
        await open.advance(.seconds(3))
        #expect(open.output == "")
    }

    @Test("Every timer program the timer tests run, here and in TimerLimitTests, compiles with swiftc", arguments: acceptedTimerPrograms.indices)
    func timerProgramsCompileWithSwiftc(index: Int) async throws {
        #expect(try await NativeCompiler.swiftcAccepts(source: acceptedTimerPrograms[index]))
    }
}

@MainActor
private final class ActionEnd {
    var hasEnded = false
}

private func taskModifierAction(in root: ViewNode) -> Int? {
    var found: Int?
    func visit(_ node: ViewNode) {
        if node.api == -42, found == nil {
            found = node.action(1)
        }
        for argument in node.arguments {
            switch argument {
            case .view(let child)?: visit(child)
            case .views(let children)?: children.forEach(visit)
            default: continue
            }
        }
    }
    visit(root)
    return found
}

private func timerTexts(in root: ViewNode) -> [String] {
    var found: [String] = []
    func visit(_ node: ViewNode) {
        if node.api == -1 {
            found.append(node.arguments.map { argument -> String in
                switch argument {
                case .string(let text)?: text
                case .int(let value)?: String(value)
                default: ""
                }
            }.joined())
        }
        for argument in node.arguments {
            switch argument {
            case .view(let child)?: visit(child)
            case .views(let children)?: children.forEach(visit)
            default: continue
            }
        }
    }
    visit(root)
    return found
}

private let liveTimerProgram = """
import SwiftUI

struct ContentView: View {
    @State private var ticks = 0
    let timer = Timer.publish(every: 0.03, on: .main, in: .common).autoconnect()

    var body: some View {
        Text("Ticks \\(ticks)")
            .padding()
            .onReceive(timer) { _ in
                ticks += 1
                if ticks == 10 {
                    timer.upstream.connect().cancel()
                }
            }
    }
}
"""

@MainActor
func checkTimersTickInALiveWindow() async throws {
    guard case .compiled(let compiled) = compileProgram(source: liveTimerProgram), let live = LiveProgram(compiled) else {
        Issue.record("engine did not produce a view")
        return
    }
    let deadline = ContinuousClock.now + .seconds(10)
    while live.model.node.map(timerTexts)?.contains("Ticks 10") != true, ContinuousClock.now < deadline {
        let start = ContinuousClock.now
        try await Task.sleep(for: .milliseconds(20))
        #expect(start.duration(to: .now) < .seconds(1), "the main thread stalled while a timer was ticking")
    }
    #expect(live.model.node.map(timerTexts)?.contains("Ticks 10") == true)
    try await Task.sleep(for: .milliseconds(200))
    #expect(live.model.node.map(timerTexts)?.contains("Ticks 10") == true, "the timer ticked after it was cancelled")
    #expect(live.session.clock.now > .zero)
    #expect(await live.finish() == LeakReport(liveObjects: 0, liveBytes: 0))
}
