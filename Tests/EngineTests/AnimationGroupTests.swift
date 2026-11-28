import Engine
import EngineBytecode
import EngineVM
import Testing

private func groupSession(_ body: String, stepQuantum: Int = .max) -> ProgramSession? {
    guard case .compiled(let compiled) = compileProgram(source: "import SwiftUI\n\n" + body) else { return nil }
    return ProgramSession(compiled, stepQuantum: stepQuantum)
}

private func rendered(_ outcome: ViewOutcome) -> ViewNode? {
    if case .rendered(let node) = outcome { return node }
    return nil
}

private func texts(in root: ViewNode) -> [String] {
    var found: [String] = []
    func visit(_ node: ViewNode) {
        for argument in node.arguments {
            switch argument {
            case .string(let text)?: found.append(text)
            case .view(let child)? where child.api == -1:
                found.append(child.arguments.map { part -> String in
                    switch part {
                    case .string(let text)?: text
                    case .int(let value)?: String(value)
                    default: ""
                    }
                }.joined())
            case .view(let child)?: visit(child)
            case .views(let children)?: children.forEach(visit)
            default: continue
            }
        }
    }
    visit(root)
    return found
}

private func actions(in root: ViewNode) -> [Int] {
    var found: [Int] = []
    func visit(_ node: ViewNode) {
        for argument in node.arguments {
            switch argument {
            case .action(let id)?: found.append(id)
            case .view(let child)?: visit(child)
            case .views(let children)?: children.forEach(visit)
            default: continue
            }
        }
    }
    visit(root)
    return found
}

private func bindingIDs(in root: ViewNode) -> [Int] {
    var found: [Int] = []
    func visit(_ node: ViewNode) {
        for argument in node.arguments {
            switch argument {
            case .boolBinding(let id, _)?: found.append(id)
            case .view(let child)?: visit(child)
            case .views(let children)?: children.forEach(visit)
            default: continue
            }
        }
    }
    visit(root)
    return found
}

private func isAnimated(_ transaction: BatchTransaction) -> Bool {
    if case .animation(_?) = transaction { return true }
    return false
}

private let threeGroupsProgram = """
struct ContentView: View {
    @State private var a = 0
    @State private var b = 0
    @State private var c = 0

    var body: some View {
        VStack {
            Text("a \\(a) b \\(b) c \\(c)")
            Button("Go") {
                withAnimation(.linear(duration: 1)) { a = 1 }
                b = 2
                withAnimation(.easeIn(duration: 1)) { c = 3 }
            }
            Button("Inside then outside") {
                withAnimation(.linear(duration: 1)) { a = 150 }
                a = 200
            }
            Button("Only inside") {
                withAnimation(.linear(duration: 1)) { a += 1 }
            }
            Button("Plain") { b += 1 }
            Button("Same animation twice") {
                withAnimation(.linear(duration: 1)) { a += 1 }
                withAnimation(.linear(duration: 1)) { b += 1 }
            }
            Button("Empty animation between") {
                a += 1
                withAnimation(.linear(duration: 1)) {}
                b += 1
            }
        }
    }
}
"""

extension OneAtATimeOnTheMainActor {
@MainActor
@Suite(.serialized)
struct AnimationGroupTests {
    @Test func eachTransactionPublishesTheStateAsItsLastChangeLeftIt() async throws {
        let session = try #require(groupSession(threeGroupsProgram))
        let ids = actions(in: try #require(rendered(session.outcome)))
        let outcome = await session.handle([.action(ids[0])])
        let steps = session.takeIntermediateSteps()
        let final = session.takeTransaction()
        #expect(steps.map { texts(in: $0.node).first } == ["a 1 b 0 c 0", "a 1 b 2 c 0"])
        #expect(steps.count == 2 && isAnimated(steps[0].transaction) && steps[1].transaction == .plain)
        #expect(isAnimated(final) && final != steps.first?.transaction)
        #expect(texts(in: try #require(rendered(outcome))).first == "a 1 b 2 c 3")
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func aValueChangedInsideAndThenOutsideShowsItsAnimatedValueFirst() async throws {
        let session = try #require(groupSession(threeGroupsProgram))
        let ids = actions(in: try #require(rendered(session.outcome)))
        let outcome = await session.handle([.action(ids[1])])
        let steps = session.takeIntermediateSteps()
        #expect(steps.map { texts(in: $0.node).first } == ["a 150 b 0 c 0"])
        #expect(session.takeTransaction() == .plain)
        #expect(texts(in: try #require(rendered(outcome))).first == "a 200 b 0 c 0")
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func oneTransactionPublishesOnceAndEqualAnimationsJoinOneGroup() async throws {
        let session = try #require(groupSession(threeGroupsProgram))
        let ids = actions(in: try #require(rendered(session.outcome)))
        for (index, animated) in [(2, true), (3, false), (4, true), (5, false)] {
            _ = await session.handle([.action(ids[index])])
            #expect(session.takeIntermediateSteps().isEmpty, "action \(index) published more than once")
            #expect(isAnimated(session.takeTransaction()) == animated, "action \(index)")
        }
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func aPauseInsideWithAnimationKeepsItsTransaction() async throws {
        for quantum in [1, 3] {
            let session = try #require(groupSession(threeGroupsProgram, stepQuantum: quantum))
            let ids = actions(in: try #require(rendered(session.outcome)))
            _ = await session.handle([.action(ids[0])])
            let steps = session.takeIntermediateSteps()
            #expect(steps.map { texts(in: $0.node).first } == ["a 1 b 0 c 0", "a 1 b 2 c 0"], "quantum \(quantum)")
            #expect(isAnimated(session.takeTransaction()))
            #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
        }
    }

    @Test func observableWritesAndChildBindingsRecordTheirTransactions() async throws {
        let session = try #require(groupSession("""
        @Observable
        final class Model {
            var x = 0
            var y = 0
        }

        struct Child: View {
            @Binding var value: Int

            var body: some View {
                Button("Child \\(value)") {
                    withAnimation(.linear(duration: 1)) { value += 1 }
                    value += 10
                }
            }
        }

        struct ContentView: View {
            @State private var model = Model()
            @State private var count = 0

            var body: some View {
                VStack {
                    Text("x \\(model.x) y \\(model.y)")
                    Button("Model") {
                        withAnimation(.linear(duration: 1)) { model.x += 1 }
                        model.y += 1
                    }
                    Child(value: $count)
                }
            }
        }
        """))
        let ids = actions(in: try #require(rendered(session.outcome)))
        _ = await session.handle([.action(ids[0])])
        #expect(session.takeIntermediateSteps().map { texts(in: $0.node).first } == ["x 1 y 0"])
        #expect(session.takeTransaction() == .plain)
        let outcome = await session.handle([.action(ids[1])])
        #expect(session.takeIntermediateSteps().map { texts(in: $0.node)[2] } == ["Child 1"])
        #expect(session.takeTransaction() == .plain)
        #expect(texts(in: try #require(rendered(outcome)))[2] == "Child 11")
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func anAnimatedBindingAnimatesOnlyTheWriteItCommits() async throws {
        let session = try #require(groupSession("""
        struct ContentView: View {
            @State private var on = false
            @State private var other = false

            var body: some View {
                VStack {
                    Toggle("On", isOn: $on.animation(.linear(duration: 1)))
                    Toggle("Other", isOn: $other)
                }
            }
        }
        """))
        let root = try #require(rendered(session.outcome))
        let commit = try #require(actions(in: root).first)
        let bindings = bindingIDs(in: root)
        _ = await session.handle([.action(commit), .write(bindings[0], .bool(true)), .write(bindings[1], .bool(true))])
        let steps = session.takeIntermediateSteps()
        #expect(steps.count == 1 && isAnimated(steps[0].transaction))
        #expect(session.takeTransaction() == .plain)
        _ = await session.handle([.write(bindings[1], .bool(false))])
        #expect(session.takeIntermediateSteps().isEmpty)
        #expect(session.takeTransaction() == .plain)
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func aTaskContinuationAnimatesOnlyInsideWithAnimation() async throws {
        let session = try #require(groupSession("""
        struct ContentView: View {
            @State private var a = 0
            @State private var b = 0

            var body: some View {
                Text("a \\(a) b \\(b)")
                    .task {
                        b = 1
                        withAnimation(.linear(duration: 1)) { a = 1 }
                    }
            }
        }
        """))
        let root = try #require(rendered(session.outcome))
        let task = try #require(actions(in: root).first)
        _ = await session.handle([.startTask(action: task, token: 1)])
        #expect(session.takeIntermediateSteps().map { texts(in: $0.node).first } == ["a 0 b 1"])
        #expect(isAnimated(session.takeTransaction()))
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test(arguments: [
        "Text(\"x \\([10, 20][a == 1 ? 5 : 0])\")",
        "Text(\"x \\((0..<(a == 1 ? 10_000_000 : 1)).reduce(0, +))\")",
    ])
    func aStopWhileAnEarlierGroupIsDrawnStoresTheFinalSettings(body: String) async throws {
        guard case .compiled(let compiled) = compileProgram(source: """
        import SwiftUI

        struct ContentView: View {
            @AppStorage("level") private var level = 0
            @State private var a = 0

            var body: some View {
                VStack {
                    \(body)
                    Button("Go") {
                        withAnimation(.linear(duration: 1)) {
                            level = 1
                            a = 1
                        }
                        level = 2
                        a = 2
                    }
                }
            }
        }
        """) else {
            Issue.record("the program was rejected")
            return
        }
        let store = InMemorySettingsStore()
        let session = ProgramSession(compiled, eventSteps: 1_000_000, settings: store)
        let ids = actions(in: try #require(rendered(session.outcome)))
        let outcome = await session.handle([.action(ids[0])])
        #expect(rendered(outcome) == nil, "the intermediate tree did not stop the program")
        #expect(store.settings["level"] == .int(2))
        _ = session.close()
        #expect(store.settings["level"] == .int(2))
    }

    @Test func savedStateOfManyObjectsAfterTheFirstGroupStopsAtItsLimit() async throws {
        let session = try #require(groupSession("""
        @Observable
        final class Cell {
            var a = 0
            var b = 0
            var c = 0
            var d = 0
            var e = 0
            var f = 0
            var g = 0
        }

        struct ContentView: View {
            @State private var cells: [Cell] = []
            @State private var flag = false

            var body: some View {
                VStack {
                    Text("cells \\(cells.count)")
                    Button("Fill") {
                        var made: [Cell] = []
                        for _ in 0..<140_000 { made.append(Cell()) }
                        cells = made
                    }
                    Button("Touch") {
                        withAnimation(.linear(duration: 1)) { flag.toggle() }
                        for cell in cells { cell.a += 1 }
                    }
                }
            }
        }
        """))
        let ids = actions(in: try #require(rendered(session.outcome)))
        _ = await session.handle([.action(ids[0])])
        let outcome = await session.handle([.action(ids[1])])
        #expect(session.failure?.reason == .animationSnapshotsTooLarge, "\(outcome)")
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func withAnimationOutsideABatchLeavesNothingBehind() throws {
        guard case .compiled(let compiled) = compileProgram(source: """
        import SwiftUI

        struct ContentView: View {
            var body: some View { Text(title()) }

            func title() -> String {
                withAnimation(.easeIn) { "Hello" }
            }
        }
        """) else {
            Issue.record("the program was rejected")
            return
        }
        #expect(evaluateRootView(compiled).leftover == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func tenThousandAnimationsInOneActionPublishABoundedNumberOfTreesWithoutStalling() async throws {
        let session = try #require(groupSession("""
        struct ContentView: View {
            @State private var values = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
            @State private var plain = 0

            var body: some View {
                VStack {
                    Text("plain \\(plain) first \\(values[0])")
                    Button("Go") {
                        for index in 0..<10_000 {
                            withAnimation(.linear(duration: Double(index % 97) / 10 + 0.1)) { values[index % 10] += 1 }
                            plain += 1
                        }
                    }
                }
            }
        }
        """))
        let ids = actions(in: try #require(rendered(session.outcome)))
        var outcome = session.outcome
        let gap = await longestMainThreadGap {
            outcome = await session.handle([.action(ids[0])])
        }
        #expect(gap < longGapLimit)
        #expect(session.takeIntermediateSteps().count == maximumAnimationGroups - 1)
        #expect(texts(in: try #require(rendered(outcome))).first == "plain 10000 first 1000")
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }
}
}

private let compoundImmediateProgram = """
@Observable
final class Model {
    var total = 10
}

struct ContentView: View {
    @State private var count = 0
    @State private var model = Model()

    var body: some View {
        VStack {
            Text("count \\(count) total \\(model.total)")
            Button("Count in an animation, total outside") {
                withAnimation(.linear(duration: 1)) { count += 1 }
                model.total -= 3
            }
            Button("Total in an animation, count outside") {
                withAnimation(.linear(duration: 1)) { model.total += 32767 }
                count -= 32768
            }
        }
    }
}
"""

extension OneAtATimeOnTheMainActor {
@MainActor
@Suite(.serialized)
struct CompoundImmediateWriteTests {
    @Test func compoundImmediatesOnStateAndObservableFieldsAreNotedInTheirGroups() async throws {
        let session = try #require(groupSession(compoundImmediateProgram))
        let ids = actions(in: try #require(rendered(session.outcome)))
        var outcome = await session.handle([.action(ids[0])])
        var steps = session.takeIntermediateSteps()
        #expect(steps.map { texts(in: $0.node).first } == ["count 1 total 10"])
        #expect(steps.count == 1 && isAnimated(steps[0].transaction))
        #expect(session.takeTransaction() == .plain)
        #expect(texts(in: try #require(rendered(outcome))).first == "count 1 total 7")
        outcome = await session.handle([.action(ids[1])])
        steps = session.takeIntermediateSteps()
        #expect(steps.map { texts(in: $0.node).first } == ["count 1 total 32774"])
        #expect(steps.count == 1 && isAnimated(steps[0].transaction))
        #expect(session.takeTransaction() == .plain)
        #expect(texts(in: try #require(rendered(outcome))).first == "count -32767 total 32774")
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }
}
}
