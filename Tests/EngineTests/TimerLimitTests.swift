import Engine
import EngineBytecode
import EngineVM
import Testing

@MainActor
private final class TimerLimitHarness {
    let session: ProgramSession
    let clock = ManualClock()
    var events: [ProgramEvent] = []

    init?(_ source: String, eventSteps: Int = defaultEventSteps) {
        guard case .compiled(let compiled) = compileProgram(source: source) else { return nil }
        session = ProgramSession(compiled, eventSteps: eventSteps)
        session.clock = clock
        session.taskReady = { [unowned self] event in events.append(event) }
        session.startPendingTasks()
    }

    func advance(_ delay: Duration) async {
        let target = clock.now + delay
        while let next = clock.nextDeadline, next <= target {
            clock.advance(by: next - clock.now)
            while !events.isEmpty {
                let batch = events
                events = []
                _ = await session.handle(batch)
            }
        }
        clock.advance(by: target - clock.now)
    }

    var failure: TrapReason? {
        session.failure?.reason
    }
}

private let floodingTimers = """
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

private let fastestTimer = """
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

private let endlessTick = """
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

private let cancellingForever = """
import SwiftUI

struct ContentView: View {
    let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        Button("Stop") {
            while true {
                timer.upstream.connect().cancel()
            }
        }
        .onReceive(timer) { _ in print("tick") }
    }
}
"""

extension OneAtATimeOnTheMainActor {
@MainActor
@Suite(.serialized)
struct TimerLimitTests {
    @Test func timersThatTogetherFireTooOftenStopWithTooManyTimerTicks() async throws {
        let harness = try #require(TimerLimitHarness(floodingTimers))
        let started = ContinuousClock.now
        await harness.advance(.seconds(2))
        #expect(harness.failure == .tooManyTimerTicks)
        #expect(harness.clock.scheduledCount == 0)
        #expect(ContinuousClock.now - started < .seconds(3))
    }

    @Test func theFastestAcceptedTimerTicksAHundredTimesASecondWithinItsBudget() async throws {
        let harness = try #require(TimerLimitHarness(fastestTimer))
        let started = ContinuousClock.now
        await harness.advance(.seconds(5))
        #expect(harness.failure == nil)
        #expect(harness.session.takeOutput() == "500 ticks\n")
        #expect(ContinuousClock.now - started < .seconds(5))
    }

    @Test func aTickWhoseClosureNeverFinishesStopsAtTheStepLimit() async throws {
        let harness = try #require(TimerLimitHarness(endlessTick, eventSteps: 1_000_000))
        let started = ContinuousClock.now
        await harness.advance(.seconds(1))
        #expect(harness.failure == .stepLimitExceeded)
        #expect(harness.clock.scheduledCount == 0)
        #expect(ContinuousClock.now - started < .seconds(3))
    }

    @Test func cancellingATimerInAnEndlessLoopStopsAtTheStepLimitWithBoundedMemory() async throws {
        let harness = try #require(TimerLimitHarness(cancellingForever, eventSteps: 2_000_000))
        guard case .rendered(let node) = harness.session.outcome, let stop = firstAction(in: node) else {
            Issue.record("no button")
            return
        }
        let started = ContinuousClock.now
        _ = await harness.session.handle([.action(stop)])
        #expect(harness.failure == .stepLimitExceeded)
        #expect(harness.session.liveObjects < 1_000)
        #expect(ContinuousClock.now - started < .seconds(5))
    }
}
}

private func firstAction(in root: ViewNode) -> Int? {
    for argument in root.arguments {
        switch argument {
        case .action(let id)?: return id
        case .view(let child)?: if let found = firstAction(in: child) { return found }
        case .views(let children)?: for child in children { if let found = firstAction(in: child) { return found } }
        default: continue
        }
    }
    return nil
}
