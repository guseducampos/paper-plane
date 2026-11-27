import Engine
import EngineBytecode
import EngineVM
import Testing

@MainActor
private final class ClockedSession {
    let session: ProgramSession
    let clock = ManualClock()
    var events: [ProgramEvent] = []

    init?(_ source: String) {
        guard case .compiled(let compiled) = compileProgram(source: source) else { return nil }
        session = ProgramSession(compiled)
        session.clock = clock
        session.taskReady = { [unowned self] event in events.append(event) }
        session.startPendingTasks()
    }

    func startTasks() async {
        guard case .rendered(let node) = session.outcome else { return }
        var token = 0
        for action in taskActions(in: node) {
            token += 1
            _ = await session.handle([.startTask(action: action, token: token)])
        }
        await deliver()
    }

    func deliver() async {
        while !events.isEmpty {
            let batch = events
            events = []
            _ = await session.handle(batch)
        }
    }

    func tick(_ delay: Duration) async {
        clock.advance(by: delay)
        await deliver()
    }
}

private func taskActions(in root: ViewNode) -> [Int] {
    var found: [Int] = []
    func visit(_ node: ViewNode) {
        if node.api == -42, case .action(let id)? = node.argumentValue(1) { found.append(id) }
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

private let rows = "ForEach(0..<50, id: \\.self) { i in Button(\"Row \\(i)\") { b = i } }"

private let animatedTaskProgram = """
import SwiftUI

struct ContentView: View {
    @State private var a = 0
    @State private var b = 0

    var body: some View {
        VStack {
            Text("a \\(a) b \\(b)")
                .onChange(of: a) { old, new in b = new }
            \(rows)
        }
        .task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(100))
                withAnimation(.linear(duration: 0.05)) { a += 1 }
                b += 1
            }
        }
    }
}
"""

private let animatedTimerProgram = """
import SwiftUI

struct ContentView: View {
    @State private var a = 0
    @State private var b = 0
    let timer = Timer.publish(every: 0.1, on: .main, in: .common).autoconnect()

    var body: some View {
        VStack {
            Text("a \\(a) b \\(b)")
                .onChange(of: a) { old, new in b = new }
            \(rows)
        }
        .onReceive(timer) { _ in
            withAnimation(.linear(duration: 0.05)) { a += 1 }
            b += 1
        }
    }
}
"""

extension OneAtATimeOnTheMainActor {
@MainActor
@Suite(.serialized)
struct IntermediateActionTests {
    @Test(arguments: [animatedTaskProgram, animatedTimerProgram])
    func groupsPublishedForeverKeepABoundedNumberOfActions(source: String) async throws {
        let running = try #require(ClockedSession(source))
        await running.startTasks()
        await running.tick(.milliseconds(100))
        let early = running.session.liveObjects
        for _ in 0..<2_000 {
            await running.tick(.milliseconds(100))
        }
        #expect(running.session.failure == nil)
        #expect(running.session.liveObjects <= early + 60, "live objects grew from \(early) to \(running.session.liveObjects)")
        _ = running.session.close()
    }
}
}
