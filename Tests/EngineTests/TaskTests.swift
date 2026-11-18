import Engine
import EngineBytecode
import EngineVM
import Testing

private let taskModifierAPI = -42

@MainActor
private final class TaskHarness {
    let session: ProgramSession
    let clock = ManualClock()
    var events: [ProgramEvent] = []
    var finishedTokens: [Int] = []
    private var nextToken = 0

    init?(_ body: String, eventSteps: Int = defaultEventSteps) {
        guard case .compiled(let compiled) = compileProgram(source: "import SwiftUI\n\n" + body) else { return nil }
        session = ProgramSession(compiled, eventSteps: eventSteps)
        session.clock = clock
        session.taskReady = { [unowned self] event in events.append(event) }
        session.taskFinished = { [unowned self] token in finishedTokens.append(token) }
    }

    var node: ViewNode? {
        if case .rendered(let node) = session.outcome { return node }
        return nil
    }

    var trapReason: String? {
        if case .trapped(let trap) = session.outcome { return trap.reason }
        return nil
    }

    func deliver() async {
        var rounds = 0
        while !events.isEmpty, rounds < 1000 {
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

    @discardableResult
    func startViewTasks() async -> [Int] {
        guard let node else { return [] }
        var tokens: [Int] = []
        for action in taskActions(in: node) {
            nextToken += 1
            tokens.append(nextToken)
            _ = await session.handle([.startTask(action: action, token: nextToken)])
        }
        await deliver()
        return tokens
    }

    func press(_ label: String) async {
        guard let node, let action = action(labeled: label, in: node) else {
            Issue.record("no button \(label)")
            return
        }
        _ = await session.handle([.action(action)])
        await deliver()
    }

    func cancel(token: Int) async {
        _ = await session.handle([.cancelTask(token: token)])
        await deliver()
    }
}

private func taskActions(in root: ViewNode) -> [Int] {
    var found: [Int] = []
    func visit(_ node: ViewNode) {
        if node.api == taskModifierAPI {
            found.append(node.action(1))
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

private func strings(in root: ViewNode) -> [String] {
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
            case .string(let text)? where node.api != -1: found.append(text)
            case .view(let child)?: visit(child)
            case .views(let children)?: children.forEach(visit)
            default: continue
            }
        }
    }
    visit(root)
    return found
}

private func action(labeled label: String, in root: ViewNode) -> Int? {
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

@MainActor
private final class BatchEnd {
    var hasEnded = false
}

private let ticker = """
struct ContentView: View {
    @State private var ticks = 0

    var body: some View {
        Text("Ticks \\(ticks)")
            .task {
                print("started")
                while !Task.isCancelled {
                    try? await Task.sleep(for: .seconds(1))
                    ticks += 1
                }
                print("stopped at", ticks)
            }
    }
}
"""

extension OneAtATimeOnTheMainActor {
@MainActor
@Suite(.serialized)
struct TaskSessionTests {
    @Test func aTaskTicksOnTheHostClockAndEndsWhenCancelled() async throws {
        let harness = try #require(TaskHarness(ticker))
        let tokens = await harness.startViewTasks()
        #expect(harness.session.takeOutput() == "started\n")
        #expect(harness.session.liveTaskCount == 1)
        #expect(strings(in: try #require(harness.node)).contains("Ticks 0"))
        await harness.advance(.milliseconds(999))
        #expect(strings(in: try #require(harness.node)).contains("Ticks 0"))
        await harness.advance(.seconds(2) + .milliseconds(1))
        #expect(strings(in: try #require(harness.node)).contains("Ticks 3"))
        await harness.cancel(token: tokens[0])
        #expect(harness.session.takeOutput() == "stopped at 4\n")
        #expect(harness.finishedTokens == tokens)
        #expect(harness.session.failure == nil)
        #expect(harness.session.liveTaskCount == 0)
        #expect(harness.clock.scheduledCount == 0)
        #expect(harness.session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func aScrollProxyCalledAfterItsReaderLeftTheTreeIsHarmless() async throws {
        let harness = try #require(TaskHarness("""
        struct ContentView: View {
            @State private var shows = true
            @State private var log = "waiting"

            var body: some View {
                VStack {
                    Button("Hide") { shows = false }
                    Text(log)
                    if shows {
                        ScrollViewReader { proxy in
                            ScrollView {
                                ForEach(0..<20, id: \\.self) { row in Text("Row \\(row)") }
                            }
                            Button("Later") {
                                Task {
                                    try? await Task.sleep(for: .seconds(1))
                                    proxy.scrollTo(5)
                                    log = "scrolled"
                                }
                            }
                        }
                    }
                }
            }
        }
        """))
        await harness.press("Later")
        await harness.press("Hide")
        #expect(!strings(in: try #require(harness.node)).contains("Row 0"))
        await harness.advance(.seconds(1))
        #expect(harness.session.failure == nil)
        #expect(strings(in: try #require(harness.node)).contains("scrolled"))
        #expect(!strings(in: try #require(harness.node)).contains("Row 0"))
        #expect(harness.session.liveTaskCount == 0)
        #expect(harness.session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func aTaskStartedInAnActionWritesStateAfterItsSleep() async throws {
        let harness = try #require(TaskHarness("""
        struct ContentView: View {
            @State private var count = 0

            var body: some View {
                VStack {
                    Text("Count \\(count)")
                    Button("Add later") {
                        Task {
                            print("task runs")
                            try? await Task.sleep(for: .milliseconds(10))
                            count += 1
                            print("after sleep", count)
                        }
                        print("action ends")
                    }
                }
            }
        }
        """))
        await harness.press("Add later")
        #expect(harness.session.takeOutput() == "action ends\ntask runs\n")
        #expect(strings(in: try #require(harness.node)).contains("Count 0"))
        await harness.advance(.milliseconds(10))
        #expect(harness.session.takeOutput() == "after sleep 1\n")
        #expect(strings(in: try #require(harness.node)).contains("Count 1"))
        #expect(harness.session.liveTaskCount == 0)
        #expect(harness.session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func aStoredTaskHandleCancelsItsSleep() async throws {
        let harness = try #require(TaskHarness("""
        struct ContentView: View {
            @State private var message = "idle"
            @State private var job: Task<Void, Never>?

            var body: some View {
                VStack {
                    Text(message)
                    Button("Start") {
                        job = Task { await load() }
                    }
                    Button("Stop") {
                        job?.cancel()
                    }
                }
            }

            func load() async {
                message = "loading"
                do {
                    try await Task.sleep(for: .seconds(5))
                    message = "loaded"
                } catch {
                    message = "cancelled \\(error)"
                }
            }
        }
        """))
        await harness.press("Start")
        #expect(strings(in: try #require(harness.node)).contains("loading"))
        await harness.advance(.seconds(1))
        await harness.press("Stop")
        #expect(strings(in: try #require(harness.node)).contains("cancelled CancellationError()"))
        #expect(harness.clock.scheduledCount == 0)
        await harness.press("Start")
        await harness.advance(.seconds(5))
        #expect(strings(in: try #require(harness.node)).contains("loaded"))
        #expect(harness.session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func aTaskThatOutlivesItsViewWritesNothingVisibleAndLeaksNothing() async throws {
        let harness = try #require(TaskHarness("""
        struct Child: View {
            @State private var value = 0

            var body: some View {
                Text("Child \\(value)")
                    .task {
                        try? await Task.sleep(for: .seconds(1))
                        value = 7
                        print("child wrote", value)
                    }
            }
        }

        struct ContentView: View {
            @State private var showsChild = true

            var body: some View {
                VStack {
                    Button("Hide") { showsChild = false }
                    if showsChild {
                        Child()
                    }
                }
            }
        }
        """))
        await harness.startViewTasks()
        await harness.press("Hide")
        #expect(!strings(in: try #require(harness.node)).contains("Child 0"))
        await harness.advance(.seconds(1))
        #expect(harness.session.takeOutput() == "child wrote 7\n")
        #expect(harness.node != nil)
        #expect(!strings(in: try #require(harness.node)).contains { $0.hasPrefix("Child") })
        #expect(harness.session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func aTaskInATightLoopStopsAtTheStepLimit() async throws {
        let harness = try #require(TaskHarness("""
        struct ContentView: View {
            @State private var count = 0

            var body: some View {
                Text("\\(count)")
                    .task {
                        while !Task.isCancelled {
                            count += 1
                        }
                    }
            }
        }
        """, eventSteps: 200_000))
        await harness.startViewTasks()
        #expect(harness.trapReason == TrapReason.stepLimitExceeded.message)
        #expect(harness.session.failure?.reason == .stepLimitExceeded)
        #expect(harness.session.failure?.line == 9)
        #expect(harness.finishedTokens == [1])
        #expect(harness.session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func tooManyLiveTasksTrap() async throws {
        let harness = try #require(TaskHarness("""
        struct ContentView: View {
            var body: some View {
                Button("Flood") {
                    for _ in 0..<1000 {
                        Task {
                            try? await Task.sleep(for: .seconds(60))
                        }
                    }
                }
            }
        }
        """))
        await harness.press("Flood")
        #expect(harness.trapReason == TrapReason.tooManyTasks.message)
        #expect(harness.clock.scheduledCount == 0)
        #expect(harness.session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func sleepingTasksAreReleasedWhenTheSessionCloses() async throws {
        let harness = try #require(TaskHarness("""
        struct ContentView: View {
            @State private var names = ["a", "b"]

            var body: some View {
                Button("Sleep") {
                    for name in names {
                        Task {
                            let held = [name, name + name]
                            try? await Task.sleep(for: .seconds(60))
                            print(held)
                        }
                    }
                }
            }
        }
        """))
        await harness.press("Sleep")
        #expect(harness.session.liveTaskCount == 2)
        #expect(harness.clock.scheduledCount == 2)
        #expect(harness.session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test(arguments: [
        "while true { try? await Task.sleep(for: .milliseconds(20)); ticks += 1 }",
        "while true { await Task.yield(); ticks += 1 }",
    ])
    func aCancelledTaskThatKeepsLoopingLetsTheBatchEnd(_ loop: String) async throws {
        let harness = try #require(TaskHarness("""
        struct ContentView: View {
            @State private var ticks = 0

            var body: some View {
                Text("\\(ticks)")
                    .task {
                        \(loop)
                    }
            }
        }
        """))
        let tokens = await harness.startViewTasks()
        let session = harness.session
        let batch = BatchEnd()
        let cancelled = Task { @MainActor in
            _ = await session.handle([.cancelTask(token: tokens[0])])
            let resumed = harness.events
            harness.events = []
            _ = await session.handle(resumed)
            batch.hasEnded = !resumed.isEmpty
        }
        let deadline = ContinuousClock.now + .seconds(5)
        while !batch.hasEnded, ContinuousClock.now < deadline {
            try await Task.sleep(for: .milliseconds(10))
        }
        #expect(batch.hasEnded, "the batch that cancelled the task never ended")
        if !batch.hasEnded { _ = session.close() }
        await cancelled.value
        #expect(session.liveTaskCount == 1)
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func viewTasksPastTheLimitTrap() async throws {
        let harness = try #require(TaskHarness("""
        struct ContentView: View {
            @State private var started = 0

            var body: some View {
                VStack {
                    ForEach(0..<300, id: \\.self) { index in
                        Text("\\(index)")
                            .task {
                                started += 1
                                try? await Task.sleep(for: .seconds(60))
                            }
                    }
                }
            }
        }
        """))
        await harness.startViewTasks()
        #expect(harness.trapReason == TrapReason.tooManyTasks.message)
        #expect(harness.session.failure?.reason == .tooManyTasks)
        #expect(harness.clock.scheduledCount == 0)
        #expect(harness.session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func aTaskIdRestartsTheTaskWhenItChanges() async throws {
        let harness = try #require(TaskHarness("""
        struct ContentView: View {
            @State private var page = 1

            var body: some View {
                Button("Next") { page += 1 }
                    .task(id: page) {
                        print("load page", page)
                    }
            }
        }
        """))
        await harness.startViewTasks()
        await harness.press("Next")
        await harness.startViewTasks()
        #expect(harness.session.takeOutput() == "load page 1\nload page 2\n")
        #expect(harness.session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }
}
}
