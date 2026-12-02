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

private func changeCallbacks(in root: ViewNode) -> [Int] {
    var found: [Int] = []
    func visit(_ node: ViewNode) {
        if node.api == changeObserverViewAPI, case .action(let id)? = node.argumentValue(3) { found.append(id) }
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

private func buttons(in root: ViewNode) -> [Int] {
    var found: [Int] = []
    func visit(_ node: ViewNode) {
        for argument in node.arguments {
            switch argument {
            case .action(let id)? where node.api != changeObserverViewAPI: found.append(id)
            case .view(let child)?: visit(child)
            case .views(let children)?: children.forEach(visit)
            default: continue
            }
        }
    }
    visit(root)
    return found
}

extension OneAtATimeOnTheMainActor {
@MainActor
@Suite(.serialized)
struct IntermediateActionTests {
    @Test func aLargeTreeKeepsTheChangeCallbacksOfItsOwnBatch() async throws {
        guard case .compiled(let compiled) = compileProgram(source: """
        import SwiftUI

        struct ContentView: View {
            @State private var a = 0
            @State private var b = 0

            var body: some View {
                VStack {
                    Text("a \\(a) b \\(b)")
                        .onChange(of: a) { old, new in print("a changed", old, new) }
                    Button("Go") {
                        withAnimation(.linear(duration: 0.2)) { a += 1 }
                        b += 1
                    }
                    ForEach(0..<4200, id: \\.self) { i in Button("Row \\(i)") { b = i } }
                }
            }
        }
        """) else {
            Issue.record("the program was rejected")
            return
        }
        let session = ProgramSession(compiled)
        guard case .rendered(let root) = session.outcome, let go = buttons(in: root).first else {
            Issue.record("no view")
            return
        }
        _ = await session.handle([.action(go)])
        let steps = session.takeIntermediateSteps()
        let callback = try #require(steps.first.flatMap { changeCallbacks(in: $0.node).first })
        _ = await session.handle([.unattendedAction(callback)])
        #expect(session.failure == nil, "\(String(describing: session.failure))")
        #expect(session.takeOutput() == "a changed 0 1\n")
        _ = session.close()
    }

    @Test("Writes of values already held do not age the change callbacks of an earlier update")
    func heldWritesLeaveTheChangeCallbackWindowAlone() async throws {
        guard case .compiled(let compiled) = compileProgram(source: """
        import SwiftUI

        struct ContentView: View {
            @State private var name = ""
            @State private var a = 0
            @State private var b = 0

            var body: some View {
                VStack {
                    TextField("Name", text: $name)
                    Text("a \\(a) b \\(b)")
                        .onChange(of: a) { old, new in print("a changed", old, new) }
                    Button("Go") {
                        withAnimation(.linear(duration: 0.2)) { a += 1 }
                        b += 1
                    }
                }
            }
        }
        """) else {
            Issue.record("the program was rejected")
            return
        }
        let session = ProgramSession(compiled)
        guard case .rendered(let root) = session.outcome, let go = buttons(in: root).first else {
            Issue.record("no view")
            return
        }
        let field = 0
        _ = await session.handle([.action(go)])
        let steps = session.takeIntermediateSteps()
        let callback = try #require(steps.first.flatMap { changeCallbacks(in: $0.node).first })
        for _ in 0..<(intermediateActionBatches + 2) {
            #expect(await session.run([.write(field, .string(""))]) == .unchanged)
            session.write(binding: field, .string(""))
        }
        _ = await session.handle([.unattendedAction(callback)])
        #expect(session.failure == nil, "\(String(describing: session.failure))")
        #expect(session.takeOutput() == "a changed 0 1\n")
        _ = session.close()
    }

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
