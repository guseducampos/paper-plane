import Engine
import EngineBytecode
import EngineVM
import Testing

private let noLeak = LeakReport(liveObjects: 0, liveBytes: 0)

private func viewSession(_ source: String, limits: ResourceLimits = ResourceLimits()) -> ProgramSession? {
    guard case .compiled(let compiled) = compileProgram(source: "import SwiftUI\n\n" + source) else { return nil }
    return ProgramSession(compiled, limits: limits)
}

private func texts(in node: ViewNode) -> [String] {
    var found: [String] = []
    for argument in node.arguments {
        switch argument {
        case .string(let value)?: found.append(value)
        case .view(let child)?: found += texts(in: child)
        case .views(let children)?: found += children.flatMap(texts)
        default: break
        }
    }
    return found
}

private func firstAction(in node: ViewNode) -> Int? {
    for argument in node.arguments {
        switch argument {
        case .action(let id)?: return id
        case .view(let child)?: if let found = firstAction(in: child) { return found }
        case .views(let children)?:
            for child in children {
                if let found = firstAction(in: child) { return found }
            }
        default: break
        }
    }
    return nil
}

private func allActions(in node: ViewNode) -> [Int] {
    node.arguments.flatMap { argument -> [Int] in
        switch argument {
        case .action(let id)?: [id]
        case .view(let child)?: allActions(in: child)
        case .views(let children)?: children.flatMap(allActions)
        default: []
        }
    }
}

private func rendered(_ session: ProgramSession) -> ViewNode? {
    if case .rendered(let node) = session.outcome { return node }
    return nil
}

private func trap(_ outcome: RunOutcome) -> RuntimeTrap? {
    if case .trapped(let trap) = outcome { return trap }
    return nil
}

@Test func objectsInACycleAreFreedWhenTheProgramStops() throws {
    let report = try #require(measureLeaks(source: """
    final class Node {
        var next: Node?
        var items: [Node] = []
    }
    let a = Node()
    let b = Node()
    a.next = b
    b.next = a
    a.items = [a, b]
    print(a.next === b)
    """))
    #expect(report == noLeak)
}

@Test func aLongChainOfObjectsIsReleasedWithoutOverflowingTheStack() throws {
    let report = try #require(measureLeaks(source: """
    final class Link {
        var next: Link?
    }
    var head = Link()
    for _ in 0..<1_000_000 {
        let link = Link()
        link.next = head
        head = link
    }
    print("built")
    """))
    #expect(report == noLeak)
}

@Test func aLongCycleOfObjectsIsFreedWhenTheProgramStops() throws {
    let report = try #require(measureLeaks(source: """
    final class Link {
        var next: Link?
    }
    let first = Link()
    var head = first
    for _ in 0..<200_000 {
        let link = Link()
        link.next = head
        head = link
    }
    first.next = head
    print("built")
    """))
    #expect(report == noLeak)
}

@Test func objectsCountTowardTheMemoryLimit() throws {
    guard case .compiled(let compiled) = compileProgram(source: """
    final class Blob {
        var values: [Int] = []
        var next: Blob?
    }
    var head = Blob()
    while true {
        let blob = Blob()
        blob.next = head
        head = blob
    }
    """) else {
        Issue.record("the program was rejected")
        return
    }
    let result = execute(compiled, limits: ResourceLimits(maximumHeapBytes: 4_000_000))
    #expect(trap(result.outcome)?.cause == .memoryLimitExceeded)
}

extension OneAtATimeOnTheMainActor {
@MainActor
@Suite(.serialized)
struct ObjectSessionTests {
    @Test func objectsHeldByStateEnvironmentClosuresAndTasksLeaveNothingBehind() async throws {
        let session = try #require(viewSession("""
        @MainActor
        @Observable
        final class Store {
            var count = 0
            var owner: Store?
            var notes: [String] = []

            func bump() async {
                try? await Task.sleep(for: .milliseconds(1))
                count += 1
            }
        }

        struct Reader: View {
            @Environment(Store.self) private var store

            var body: some View {
                Text(String(store.count))
            }
        }

        struct ContentView: View {
            @State private var store = Store()
            @State private var action: () -> Void = {}

            var body: some View {
                VStack {
                    Button("Bump") {
                        store.owner = store
                        let held = store
                        action = { held.notes.append("x") }
                        action()
                        Task { await held.bump() }
                    }
                    Reader()
                }
                .environment(store)
            }
        }
        """))
        let root = try #require(rendered(session))
        #expect(texts(in: root).contains("0"))
        let button = try #require(firstAction(in: root))
        _ = await session.handle([.action(button)])
        let deadline = ContinuousClock.now + .seconds(20)
        while session.liveTaskCount > 0, ContinuousClock.now < deadline {
            try? await Task.sleep(for: .milliseconds(5))
        }
        #expect(session.liveTaskCount == 0)
        try? await Task.sleep(for: .milliseconds(50))
        #expect(session.close() == noLeak)
    }

    @Test func aTaskThatOutlivesItsViewKeepsItsObjectAlive() async throws {
        let session = try #require(viewSession("""
        @MainActor
        @Observable
        final class Store {
            var count = 0

            func slowBump() async {
                try? await Task.sleep(for: .milliseconds(20))
                count += 1
                print("bumped \\(count)")
            }
        }

        struct Child: View {
            @State private var store = Store()

            var body: some View {
                Button("Start") {
                    Task { await store.slowBump() }
                }
            }
        }

        struct ContentView: View {
            @State private var shown = true

            var body: some View {
                VStack {
                    Button("Hide") { shown = false }
                    if shown {
                        Child()
                    }
                }
            }
        }
        """))
        let root = try #require(rendered(session))
        let ids = allActions(in: root)
        try #require(ids.count == 2)
        _ = await session.handle([.action(ids[1])])
        _ = await session.handle([.action(ids[0])])
        #expect(allActions(in: try #require(rendered(session))).count == 1)
        let deadline = ContinuousClock.now + .seconds(20)
        while session.liveTaskCount > 0, ContinuousClock.now < deadline {
            try? await Task.sleep(for: .milliseconds(5))
        }
        try? await Task.sleep(for: .milliseconds(50))
        #expect(session.takeOutput() == "bumped 1\n")
        #expect(session.close() == noLeak)
    }
}
}

@Test func aMissingEnvironmentObjectTrapsWithItsTypeName() throws {
    guard case .compiled(let compiled) = compileProgram(source: """
    import SwiftUI

    @Observable
    final class Library {
        var books: [String] = []
    }

    struct Shelf: View {
        @Environment(Library.self) private var library

        var body: some View {
            Text("\\(library.books.count)")
        }
    }

    struct ContentView: View {
        var body: some View {
            Shelf()
        }
    }
    """) else {
        Issue.record("the program was rejected")
        return
    }
    let result = evaluateRootView(compiled)
    guard case .trapped(let trap) = result.outcome else {
        Issue.record("expected a trap, got \(result.outcome)")
        return
    }
    #expect(trap.cause == .missingEnvironmentObject)
    #expect(trap.reason.contains("No Observable object of type Library found"))
    #expect(trap.line == 9)
    #expect(result.leftover == noLeak)
}

@Test func anEnvironmentObjectReachesOnlyTheViewsInsideItsModifier() throws {
    guard case .compiled(let compiled) = compileProgram(source: """
    import SwiftUI

    @Observable
    final class Theme {
        var name: String

        init(name: String) {
            self.name = name
        }
    }

    struct Badge: View {
        @Environment(Theme.self) private var theme: Theme?

        var body: some View {
            Text(theme?.name ?? "none")
        }
    }

    struct ContentView: View {
        @State private var light = Theme(name: "light")
        @State private var dark = Theme(name: "dark")

        var body: some View {
            VStack {
                Badge()
                Badge().environment(light)
                VStack {
                    Badge()
                    Badge().environment(light)
                }
                .environment(dark)
            }
        }
    }
    """) else {
        Issue.record("the program was rejected")
        return
    }
    let result = evaluateRootView(compiled)
    guard case .rendered(let node) = result.outcome else {
        Issue.record("expected a view, got \(result.outcome)")
        return
    }
    #expect(texts(in: node) == ["none", "light", "dark", "light"])
    #expect(result.leftover == noLeak)
}

private let tallyReadPositions: [(name: String, source: String)] = [
    ("view body", """
    struct ContentView: View { var body: some View { Text("\\(Tally.shared.total)") } }
    """),
    ("view method", """
    struct ContentView: View {
        func label() -> String { "\\(Tally.shared.total)" }
        var body: some View { Text(label()) }
    }
    """),
    ("view computed property", """
    struct ContentView: View {
        var label: String { "\\(Tally.shared.total)" }
        var body: some View { Text(label) }
    }
    """),
    ("view field default", """
    struct ContentView: View {
        let total = Tally.shared.total
        var body: some View { Text("\\(total)") }
    }
    """),
    ("static property of a main actor class", """
    @MainActor final class Defaults { static let initial: Int = Tally.shared.total }
    struct ContentView: View { var body: some View { Text("\\(Defaults.initial)") } }
    """),
    ("view initializer default", """
    struct Badge: View {
        let total: Int
        init(total: Int = Tally.shared.total) { self.total = total }
        var body: some View { Text("\\(total)") }
    }
    struct ContentView: View { var body: some View { Badge() } }
    """),
    ("view method default", """
    struct ContentView: View {
        func label(_ total: Int = Tally.shared.total) -> String { "\\(total)" }
        var body: some View { Text(label()) }
    }
    """),
    ("button action", """
    struct ContentView: View { var body: some View { Button("Bump") { Tally.shared.total += 1 } } }
    """),
    ("local function in a view method", """
    struct ContentView: View {
        func label() -> String {
            func total() -> Int { Tally.shared.total }
            return "\\(total())"
        }
        var body: some View { Text(label()) }
    }
    """),
    ("local function default in a view method", """
    struct ContentView: View {
        func label() -> String {
            func describe(_ total: Int = Tally.shared.total) -> String { "\\(total)" }
            return describe()
        }
        var body: some View { Text(label()) }
    }
    """),
    ("observable method", """
    @MainActor @Observable final class Model { func label() -> String { "\\(Tally.shared.total)" } }
    struct ContentView: View { @State private var model = Model(); var body: some View { Text(model.label()) } }
    """),
    ("observable field default", """
    @MainActor @Observable final class Model { var total = Tally.shared.total }
    struct ContentView: View { @State private var model = Model(); var body: some View { Text("\\(model.total)") } }
    """),
    ("observable initializer default", """
    @MainActor @Observable final class Model {
        var total: Int
        init(total: Int = Tally.shared.total) { self.total = total }
    }
    struct ContentView: View { @State private var model = Model(); var body: some View { Text("\\(model.total)") } }
    """),
    ("observable method default", """
    @MainActor @Observable final class Model { func label(_ total: Int = Tally.shared.total) -> String { "\\(total)" } }
    struct ContentView: View { @State private var model = Model(); var body: some View { Text(model.label()) } }
    """),
    ("static method called by a view", """
    struct ContentView: View { var body: some View { Text("\\(Tally.current())") } }
    """),
    ("static method called by a view field default", """
    struct ContentView: View {
        let total = Tally.current()
        var body: some View { Text("\\(total)") }
    }
    """),
    ("static method called by an initializer default", """
    struct Badge: View {
        let total: Int
        init(total: Int = Tally.current()) { self.total = total }
        var body: some View { Text("\\(total)") }
    }
    struct ContentView: View { var body: some View { Badge() } }
    """),
    ("static method called by an observable method default", """
    @MainActor @Observable final class Model { func label(_ total: Int = Tally.current()) -> String { "\\(total)" } }
    struct ContentView: View { @State private var model = Model(); var body: some View { Text(model.label()) } }
    """),
    ("static method called by an observable field default", """
    @MainActor @Observable final class Model { var total = Tally.current() }
    struct ContentView: View { @State private var model = Model(); var body: some View { Text("\\(model.total)") } }
    """),
    ("closure in a class initializer default", """
    @MainActor final class Counter {
        let read: () -> Int
        init(read: @escaping () -> Int = { Tally.shared.total }) { self.read = read }
    }
    let counter = Counter()
    struct ContentView: View { var body: some View { Text("\\(counter.read())") } }
    """),
    ("closure in a free function default", """
    func describe(_ read: () -> Int = { Tally.shared.total }) -> String { "\\(read())" }
    struct ContentView: View { var body: some View { Text(describe()) } }
    """),
    ("closure in a view initializer default", """
    struct Badge: View {
        let read: () -> Int
        init(read: @escaping () -> Int = { Tally.shared.total }) { self.read = read }
        var body: some View { Text("\\(read())") }
    }
    struct ContentView: View { var body: some View { Badge() } }
    """),
]

private func tallyProgram(observable: Bool, reading body: String) -> String {
    """
    \(observable ? "@Observable " : "")@MainActor final class Tally {
        static let shared = Tally()
        var total = 0
        static func current() -> Int { shared.total }
    }

    \(body)
    """
}

@Test(arguments: tallyReadPositions.map(\.name))
func everyPositionThatReadsAnUnobservedClassForAViewIsRejected(_ name: String) {
    let body = tallyReadPositions.first { $0.name == name }?.source ?? ""
    guard case .rejected(let diagnostics) = compileProgram(source: "import SwiftUI\n\n" + tallyProgram(observable: false, reading: body)) else {
        Issue.record("\(name): a read of a class without @Observable was accepted")
        return
    }
    #expect(diagnostics.contains { $0.code == .unsupportedType && $0.item.contains("without @Observable") }, "\(name): \(diagnostics)")
}

@Test(arguments: tallyReadPositions.map(\.name))
func everyPositionThatReadsAnObservableSharedObjectIsAccepted(_ name: String) {
    let body = tallyReadPositions.first { $0.name == name }?.source ?? ""
    if case .rejected(let diagnostics) = compileProgram(source: "import SwiftUI\n\n" + tallyProgram(observable: true, reading: body)) {
        Issue.record("\(name): \(diagnostics)")
    }
}
