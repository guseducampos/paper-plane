import Engine
import EngineBytecode
import EngineVM
import Testing

private func navigationSession(_ body: String) -> ProgramSession? {
    guard case .compiled(let compiled) = compileProgram(source: "import SwiftUI\n\n" + body) else { return nil }
    return ProgramSession(compiled)
}

private func rendered(_ outcome: ViewOutcome) -> ViewNode? {
    if case .rendered(let node) = outcome { return node }
    return nil
}

private func nodes(withAPI api: Int, in root: ViewNode) -> [ViewNode] {
    var found: [ViewNode] = []
    func visit(_ node: ViewNode) {
        if node.api == api { found.append(node) }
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

private func pushActions(in root: ViewNode) -> [Int] {
    nodes(withAPI: navigationLinkViewAPI, in: root).map { $0.action(1) }
}

private func backAction(in root: ViewNode) -> Int? {
    nodes(withAPI: navigationContainerViewAPI, in: root).first?.action(3)
}

private func depth(of root: ViewNode) -> Int? {
    nodes(withAPI: navigationContainerViewAPI, in: root).first?.int(2)
}

private func topScreen(of root: ViewNode) -> ViewNode? {
    nodes(withAPI: navigationScreenViewAPI, in: root).max { ($0.int(0) ?? 0) < ($1.int(0) ?? 0) }
}

private func texts(in root: ViewNode) -> [String] {
    var found: [String] = []
    func visit(_ node: ViewNode) {
        for argument in node.arguments {
            switch argument {
            case .string(let text)?: found.append(text)
            case .view(let child)?: visit(child)
            case .views(let children)?: children.forEach(visit)
            default: continue
            }
        }
    }
    visit(root)
    return found
}

private let nestingProgram = """
struct Nest: View {
    let depth: Int

    var body: some View {
        NavigationStack {
            if depth > 0 {
                Nest(depth: depth - 1)
            } else {
                Text("deep")
            }
        }
    }
}

struct ContentView: View {
    var body: some View { Nest(depth: DEPTH) }
}
"""

@Test func navigationStacksNestedThroughChildViewsStopAtTheLimit() throws {
    let atLimit = try #require(navigationSession(nestingProgram.replacingOccurrences(of: "DEPTH", with: "\(maximumCostlyContainerNesting - 1)")))
    #expect(rendered(atLimit.outcome) != nil)
    #expect(atLimit.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    let pastLimit = try #require(navigationSession(nestingProgram.replacingOccurrences(of: "DEPTH", with: "\(maximumCostlyContainerNesting)")))
    guard case .trapped(let trap) = pastLimit.outcome else {
        Issue.record("expected the nesting limit to trap")
        return
    }
    #expect(trap.reason == TrapReason.containersNestedTooDeeply.message)
    #expect(pastLimit.close() == LeakReport(liveObjects: 0, liveBytes: 0))
}

@Test func tabViewsAndStacksNestedThroughChildViewsStopAtTheLimit() throws {
    let program = """
    struct Nest: View {
        let depth: Int

        var body: some View {
            TabView {
                Tab("t", systemImage: "star") {
                    NavigationStack {
                        if depth > 0 {
                            Nest(depth: depth - 1)
                        } else {
                            Text("deep")
                        }
                    }
                }
            }
        }
    }

    struct ContentView: View {
        var body: some View { Nest(depth: DEPTH) }
    }
    """
    let atLimit = try #require(navigationSession(program.replacingOccurrences(of: "DEPTH", with: "\(maximumCostlyContainerNesting / 2 - 1)")))
    #expect(rendered(atLimit.outcome) != nil)
    #expect(atLimit.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    let pastLimit = try #require(navigationSession(program.replacingOccurrences(of: "DEPTH", with: "\(maximumCostlyContainerNesting / 2)")))
    guard case .trapped(let trap) = pastLimit.outcome else {
        Issue.record("expected the nesting limit to trap")
        return
    }
    #expect(trap.reason == TrapReason.containersNestedTooDeeply.message)
    #expect(pastLimit.close() == LeakReport(liveObjects: 0, liveBytes: 0))
}

@Test func navigationStacksThatRecurseWithoutEndStopAtTheLimit() throws {
    let session = try #require(navigationSession("""
    struct Loop: View {
        var body: some View {
            NavigationStack { Loop() }
        }
    }

    struct ContentView: View {
        var body: some View { Loop() }
    }
    """))
    guard case .trapped = session.outcome else {
        Issue.record("expected a trap")
        return
    }
    #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
}

extension OneAtATimeOnTheMainActor {
@MainActor
@Suite(.serialized)
struct NavigationSessionTests {
    @Test func onlyActiveLinksBuildTheirDestinations() async throws {
        let session = try #require(navigationSession("""
        struct Detail: View {
            let number: Int

            var body: some View {
                Text("Detail \\(number)")
            }
        }

        struct ContentView: View {
            var body: some View {
                NavigationStack {
                    List {
                        ForEach(0..<100) { number in
                            NavigationLink("Row \\(number)") { Detail(number: number) }
                        }
                    }
                }
            }
        }
        """))
        let first = try #require(rendered(session.outcome))
        #expect(nodes(withAPI: navigationScreenViewAPI, in: first).isEmpty)
        #expect(!texts(in: first).contains { $0.hasPrefix("Detail") })
        let pushes = pushActions(in: first)
        #expect(pushes.count == 100)
        let pushed = try #require(rendered(await session.handle([.action(pushes[42])])))
        let screens = nodes(withAPI: navigationScreenViewAPI, in: pushed)
        #expect(screens.count == 1)
        #expect(texts(in: pushed).filter { $0.hasPrefix("Detail") } == ["Detail "])
        #expect(depth(of: pushed) == 1)
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func aViewThatLinksToItselfBuildsOnlyThePushedLevels() async throws {
        let session = try #require(navigationSession("""
        struct Page: View {
            let level: Int

            var body: some View {
                VStack {
                    Text("Level \\(level)")
                    NavigationLink("Deeper") { Page(level: level + 1) }
                }
            }
        }

        struct ContentView: View {
            var body: some View {
                NavigationStack { Page(level: 0) }
            }
        }
        """))
        var node = try #require(rendered(session.outcome))
        for expected in 1...3 {
            let push = try #require(pushActions(in: topScreen(of: node) ?? node).first)
            node = try #require(rendered(await session.handle([.action(push)])))
            #expect(depth(of: node) == expected)
            #expect(nodes(withAPI: navigationScreenViewAPI, in: node).count == expected)
        }
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func aPoppedScreenLosesItsStateAndTheRootKeepsItsOwn() async throws {
        let session = try #require(navigationSession("""
        struct Counter: View {
            @State private var taps = 0

            var body: some View {
                Button("Taps \\(taps)") { taps += 1 }
            }
        }

        struct ContentView: View {
            @State private var visits = 0

            var body: some View {
                NavigationStack {
                    VStack {
                        Button("Visits \\(visits)") { visits += 1 }
                        NavigationLink("Open") { Counter() }
                    }
                }
            }
        }
        """))
        func buttonActions(_ node: ViewNode) -> [Int] {
            var found: [Int] = []
            func visit(_ node: ViewNode) {
                for argument in node.arguments {
                    switch argument {
                    case .action(let id)? where node.api != navigationLinkViewAPI && node.api != navigationContainerViewAPI: found.append(id)
                    case .view(let child)?: visit(child)
                    case .views(let children)?: children.forEach(visit)
                    default: continue
                    }
                }
            }
            visit(node)
            return found
        }
        var node = try #require(rendered(session.outcome))
        node = try #require(rendered(await session.handle([.action(buttonActions(node)[0])])))
        let push = try #require(pushActions(in: node).first)
        node = try #require(rendered(await session.handle([.action(push)])))
        let counterTap = try #require(buttonActions(node).last)
        node = try #require(rendered(await session.handle([.action(counterTap), .action(counterTap)])))
        #expect(texts(in: node).contains("Taps "))
        let back = try #require(backAction(in: node))
        node = try #require(rendered(await session.handle([.action(back)])))
        #expect(depth(of: node) == 0)
        node = try #require(rendered(await session.handle([.action(push)])))
        #expect(depth(of: node) == 1)
        let counts = nodes(withAPI: -1, in: node).compactMap { $0.arguments.last.flatMap { $0 } }
        #expect(counts.contains(.int(0)))
        #expect(counts.contains(.int(1)))
        #expect(!counts.contains(.int(2)))
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func valuesOfEachSupportedTypePushTheirOwnDestination() async throws {
        let session = try #require(navigationSession("""
        enum Topic: Hashable {
            case about
        }

        enum Shape: Hashable {
            case square(Int)
        }

        struct ContentView: View {
            let id = UUID(uuidString: "E621E1F8-C36C-495A-93FC-0C247A3E6E5F")!

            var body: some View {
                NavigationStack {
                    VStack {
                        NavigationLink("Number", value: 7)
                        NavigationLink("Text", value: "seven")
                        NavigationLink("Identifier", value: id)
                        NavigationLink("Topic", value: Topic.about)
                        NavigationLink("Shape", value: Shape.square(3))
                    }
                    .navigationDestination(for: Int.self) { number in Text("int \\(number)") }
                    .navigationDestination(for: String.self) { text in Text("string \\(text)") }
                    .navigationDestination(for: UUID.self) { value in Text("uuid \\(value.uuidString)") }
                    .navigationDestination(for: Topic.self) { topic in Text(topic == .about ? "topic about" : "other") }
                    .navigationDestination(for: Shape.self) { shape in
                        switch shape {
                        case .square(let side): Text("square \\(side)")
                        }
                    }
                }
            }
        }
        """))
        let first = try #require(rendered(session.outcome))
        let pushes = pushActions(in: first)
        #expect(pushes.count == 5)
        var node = first
        for push in pushes {
            node = try #require(rendered(await session.handle([.action(push)])))
        }
        #expect(depth(of: node) == 5)
        let screens = nodes(withAPI: navigationScreenViewAPI, in: node)
        #expect(screens.count == 5)
        let shown = screens.map { texts(in: $0).joined() }.sorted()
        #expect(shown == ["int ", "square ", "string seven", "topic about", "uuid E621E1F8-C36C-495A-93FC-0C247A3E6E5F"].sorted())
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func twoPressesOfOneDestinationLinkInOneBatchPushItOnce() async throws {
        let session = try #require(navigationSession("""
        struct ContentView: View {
            var body: some View {
                NavigationStack {
                    NavigationLink("Open") { Text("Detail") }
                }
            }
        }
        """))
        let first = try #require(rendered(session.outcome))
        let push = try #require(pushActions(in: first).first)
        let node = try #require(rendered(await session.handle([.action(push), .action(push)])))
        #expect(depth(of: node) == 1)
        #expect(nodes(withAPI: navigationScreenViewAPI, in: node).count == 1)
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func aScreenPushedFromAListRowDrawsItsOwnLinksOutsideTheList() async throws {
        let session = try #require(navigationSession("""
        struct Detail: View {
            var body: some View {
                NavigationLink("More") { Text("More") }
            }
        }

        struct ContentView: View {
            var body: some View {
                NavigationStack {
                    List {
                        NavigationLink("Open") { Detail() }
                    }
                }
            }
        }
        """))
        let first = try #require(rendered(session.outcome))
        let rowLink = try #require(nodes(withAPI: navigationLinkViewAPI, in: first).first)
        #expect(rowLink.bool(3) == true)
        let node = try #require(rendered(await session.handle([.action(rowLink.action(1))])))
        let screen = try #require(topScreen(of: node))
        let innerLink = try #require(nodes(withAPI: navigationLinkViewAPI, in: screen).first)
        #expect(innerLink.bool(3) == false)
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }
}
}

@Test func aComputedTabBadgeBeyondTheViewLimitTraps() throws {
    guard case .compiled(let compiled) = compileProgram(source: """
    import SwiftUI

    struct ContentView: View {
        let count = 100_000

        var body: some View {
            TabView {
                Tab("Home", systemImage: "house") {
                    Text("Home")
                }
                .badge(count * count)
            }
        }
    }
    """) else {
        Issue.record("the program was rejected")
        return
    }
    guard case .trapped(let trap) = evaluateRootView(compiled).outcome else {
        Issue.record("the badge reached the bridge")
        return
    }
    #expect(trap.reason == "view argument is out of range")
}

@Test func largeTabValuesStayUncheckedBesideTheBadge() throws {
    guard case .compiled(let compiled) = compileProgram(source: """
    import SwiftUI

    struct ContentView: View {
        @State private var tab = 0

        var body: some View {
            TabView(selection: $tab) {
                Tab("Home", systemImage: "house", value: 2_000_000_000) {
                    Text("Home")
                }
                .badge(3)
            }
        }
    }
    """) else {
        Issue.record("the program was rejected")
        return
    }
    guard case .rendered = evaluateRootView(compiled).outcome else {
        Issue.record("the tab value trapped")
        return
    }
}

@Test func aLinkLabelThatFailsLeavesLaterLinksAlone() {
    guard case .rejected(let diagnostics) = compileProgram(source: """
    import SwiftUI

    struct Broken: View {
        var body: some View {
            NavigationStack {
                NavigationLink {
                    Text("Detail")
                } label: {
                    Text(missingName)
                }
            }
        }
    }

    struct ContentView: View {
        var body: some View {
            NavigationStack {
                NavigationLink("Open") { Broken() }
            }
        }
    }
    """) else {
        Issue.record("the program was accepted")
        return
    }
    #expect(diagnostics.map(\.code) == [.unknownName])
}

@Test func toolbarItemContentFollowsState() async throws {
    let session = try #require(navigationSession("""
    struct ContentView: View {
        @State private var count = 0

        var body: some View {
            NavigationStack {
                Text("Count \\(count)")
                    .toolbar {
                        ToolbarItem(placement: .principal) { Text("Center \\(count)") }
                        ToolbarItem(placement: .primaryAction) { Button("Add") { count += 1 } }
                    }
            }
        }
    }
    """))
    func integers(in node: ViewNode) -> [Int] {
        var found: [Int] = []
        func visit(_ node: ViewNode) {
            for argument in node.arguments {
                switch argument {
                case .int(let value)? where node.api == -1: found.append(value)
                case .view(let child)?: visit(child)
                case .views(let children)?: children.forEach(visit)
                default: continue
                }
            }
        }
        visit(node)
        return found
    }
    func addAction(_ node: ViewNode) -> Int? {
        nodes(withAPI: -24, in: node).flatMap { item in
            item.views(1).flatMap { child -> [Int] in
                child.arguments.compactMap { argument -> Int? in
                    if case .action(let id)? = argument { return id }
                    return nil
                }
            }
        }.first
    }
    var node = try #require(rendered(session.outcome))
    let add = try #require(addAction(node))
    node = try #require(rendered(await session.handle([.action(add)])))
    let items = nodes(withAPI: -24, in: node)
    #expect(items.flatMap(integers) == [1])
    #expect(nodes(withAPI: -23, in: node).map { integers(in: $0.view(0)) } == [[1]])
}

private func buttonAction(titled title: String, in root: ViewNode) -> Int? {
    var best: (id: Int, size: Int)?
    func visit(_ node: ViewNode) {
        if node.api != navigationLinkViewAPI, node.api != navigationContainerViewAPI {
            for argument in node.arguments {
                guard case .action(let id)? = argument else { continue }
                let shown = texts(in: node)
                if shown.contains(title), best.map({ shown.count <= $0.size }) ?? true {
                    best = (id, shown.count)
                }
            }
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
    return best?.id
}

private func reorderTrap(_ outcome: ViewOutcome) -> Bool {
    guard case .trapped(let trap) = outcome else { return false }
    return trap.cause == .navigationWouldReorder
}

extension OneAtATimeOnTheMainActor {
@MainActor
@Suite(.serialized)
struct StateDrivenDestinationTests {
    @Test func theBackButtonOnAStateDrivenScreenWritesItsBindingAndPops() async throws {
        let session = try #require(navigationSession("""
        struct Item: Hashable {
            let number: Int
        }

        struct ContentView: View {
            @State private var showing = false
            @State private var selected: Item?

            var body: some View {
                NavigationStack {
                    VStack {
                        Button("Show") { showing = true }
                        Button("Select") { selected = Item(number: 4) }
                    }
                    .navigationDestination(isPresented: $showing) { Text("Shown") }
                    .navigationDestination(item: $selected) { item in Text("Item \\(item.number)") }
                }
                .overlay { Text(showing ? "showing" : "hidden") }
                .overlay { Text(selected == nil ? "no item" : "item") }
            }
        }
        """))
        var node = try #require(rendered(session.outcome))
        let show = try #require(buttonAction(titled: "Show", in: node))
        node = try #require(rendered(await session.handle([.action(show)])))
        #expect(depth(of: node) == 1)
        #expect(texts(in: node).contains("showing"))
        let shownScreen = try #require(topScreen(of: node))
        #expect(texts(in: shownScreen).contains("Shown"))
        let back = try #require(backAction(in: node))
        node = try #require(rendered(await session.handle([.action(back)])))
        #expect(depth(of: node) == 0)
        let select = try #require(buttonAction(titled: "Select", in: node))
        node = try #require(rendered(await session.handle([.action(select)])))
        #expect(depth(of: node) == 1)
        #expect(texts(in: node).contains("item"))
        node = try #require(rendered(await session.handle([.action(back)])))
        #expect(depth(of: node) == 0)
        #expect(nodes(withAPI: navigationScreenViewAPI, in: node).isEmpty)
        node = try #require(rendered(await session.handle([.action(back)])))
        #expect(depth(of: node) == 0)
        #expect(texts(in: node).contains("hidden"))
        #expect(texts(in: node).contains("no item"))
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func aValuePushedAboveAStateDrivenScreenStops() async throws {
        let session = try #require(navigationSession("""
        struct ContentView: View {
            @State private var showing = false

            var body: some View {
                NavigationStack {
                    Button("Show") { showing = true }
                        .navigationDestination(isPresented: $showing) {
                            NavigationLink("Number", value: 1)
                        }
                        .navigationDestination(for: Int.self) { number in Text("Number \\(number)") }
                }
            }
        }
        """))
        var node = try #require(rendered(session.outcome))
        let show = try #require(buttonAction(titled: "Show", in: node))
        node = try #require(rendered(await session.handle([.action(show)])))
        let screen = try #require(topScreen(of: node))
        let link = try #require(pushActions(in: screen).first)
        #expect(reorderTrap(await session.handle([.action(link)])))
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func aValuePushedAboveADestinationLinkScreenStops() async throws {
        let session = try #require(navigationSession("""
        struct ContentView: View {
            var body: some View {
                NavigationStack {
                    NavigationLink("Detail") {
                        NavigationLink("Number", value: 1)
                    }
                    .navigationDestination(for: Int.self) { number in Text("Number \\(number)") }
                }
            }
        }
        """))
        var node = try #require(rendered(session.outcome))
        let open = try #require(pushActions(in: node).first)
        node = try #require(rendered(await session.handle([.action(open)])))
        let screen = try #require(topScreen(of: node))
        let link = try #require(pushActions(in: screen).first)
        #expect(reorderTrap(await session.handle([.action(link)])))
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func aStateDrivenPushWhileItsViewIsCoveredStops() async throws {
        let session = try #require(navigationSession("""
        struct NumberScreen: View {
            @Binding var showing: Bool

            var body: some View {
                Button("Show leaf") { showing = true }
            }
        }

        struct ContentView: View {
            @State private var showing = false

            var body: some View {
                NavigationStack {
                    NavigationLink("Number", value: 1)
                        .navigationDestination(isPresented: $showing) { Text("Leaf") }
                        .navigationDestination(for: Int.self) { _ in NumberScreen(showing: $showing) }
                }
            }
        }
        """))
        var node = try #require(rendered(session.outcome))
        let open = try #require(pushActions(in: node).first)
        node = try #require(rendered(await session.handle([.action(open)])))
        #expect(depth(of: node) == 1)
        let showLeaf = try #require(buttonAction(titled: "Show leaf", in: node))
        #expect(reorderTrap(await session.handle([.action(showLeaf)])))
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func twoStateDrivenPushesFromOneViewStop() async throws {
        let session = try #require(navigationSession("""
        struct ContentView: View {
            @State private var first = false
            @State private var second = false

            var body: some View {
                NavigationStack {
                    Button("Both") {
                        first = true
                        second = true
                    }
                    .navigationDestination(isPresented: $first) { Text("First") }
                    .navigationDestination(isPresented: $second) { Text("Second") }
                }
            }
        }
        """))
        let node = try #require(rendered(session.outcome))
        let both = try #require(buttonAction(titled: "Both", in: node))
        #expect(reorderTrap(await session.handle([.action(both)])))
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test(arguments: ["Hide", "Bump"])
    func aStateDrivenScreenWhoseViewLeavesStops(button: String) async throws {
        let session = try #require(navigationSession("""
        struct Pushed: View {
            @Binding var shows: Bool
            @Binding var counter: Int

            var body: some View {
                VStack {
                    Button("Hide") { shows = false }
                    Button("Bump") { counter += 1 }
                }
            }
        }

        struct ContentView: View {
            @State private var showing = false
            @State private var shows = true
            @State private var counter = 0

            var body: some View {
                NavigationStack {
                    VStack {
                        Button("Show") { showing = true }
                        if shows {
                            Text("Inner")
                                .navigationDestination(isPresented: $showing) { Pushed(shows: $shows, counter: $counter) }
                                .id(counter)
                        }
                    }
                }
            }
        }
        """))
        var node = try #require(rendered(session.outcome))
        let show = try #require(buttonAction(titled: "Show", in: node))
        node = try #require(rendered(await session.handle([.action(show)])))
        #expect(depth(of: node) == 1)
        let pressed = try #require(buttonAction(titled: button, in: node))
        #expect(reorderTrap(await session.handle([.action(pressed)])))
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func aStateDrivenDestinationInsideAPathStackStops() throws {
        let session = try #require(navigationSession("""
        struct Root: View {
            @State private var showing = true

            var body: some View {
                Text("Root")
                    .navigationDestination(isPresented: $showing) { Text("Shown") }
            }
        }

        struct ContentView: View {
            @State private var path: [Int] = []

            var body: some View {
                NavigationStack(path: $path) { Root() }
            }
        }
        """))
        #expect(reorderTrap(session.outcome))
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func aStateDrivenDestinationOutsideAStackDoesNothing() async throws {
        let session = try #require(navigationSession("""
        struct Outside: View {
            @State private var showing = false

            var body: some View {
                Button("Show \\(showing)") { showing = true }
                    .navigationDestination(isPresented: $showing) { Text("Shown") }
            }
        }

        struct ContentView: View {
            var body: some View { Outside() }
        }
        """))
        let node = try #require(rendered(session.outcome))
        let show = try #require(buttonAction(titled: "Show ", in: node))
        let after = try #require(rendered(await session.handle([.action(show)])))
        #expect(nodes(withAPI: navigationScreenViewAPI, in: after).isEmpty)
        #expect(!texts(in: after).contains("Shown"))
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func aDestinationThatPresentsItselfFromItsInitialStateStopsQuickly() throws {
        let start = ContinuousClock.now
        let session = try #require(navigationSession("""
        struct Page: View {
            let level: Int
            @State private var next = true

            var body: some View {
                Text("Level \\(level)")
                    .navigationDestination(isPresented: $next) { Page(level: level + 1) }
            }
        }

        struct ContentView: View {
            var body: some View {
                NavigationStack { Page(level: 0) }
            }
        }
        """))
        guard case .trapped(let trap) = session.outcome else {
            Issue.record("expected a limit to stop the program")
            return
        }
        #expect(trap.cause == .navigationTooDeep)
        #expect(ContinuousClock.now - start < .seconds(2))
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func aPathOfAHundredThousandValuesStopsBeforeBuildingThem() throws {
        let start = ContinuousClock.now
        let session = try #require(navigationSession("""
        struct ContentView: View {
            @State private var path: [Int] = Array(0..<100_000)

            var body: some View {
                NavigationStack(path: $path) {
                    Text("Root")
                        .navigationDestination(for: Int.self) { number in Text("\\(number)") }
                }
            }
        }
        """))
        guard case .trapped(let trap) = session.outcome else {
            Issue.record("expected the pushed screen limit to stop the program")
            return
        }
        #expect(trap.cause == .navigationTooDeep)
        #expect(ContinuousClock.now - start < .seconds(2))
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func aPathAtThePushedScreenLimitDraws() throws {
        let session = try #require(navigationSession("""
        struct ContentView: View {
            @State private var path: [Int] = Array(0..<\(maximumPushedScreens))

            var body: some View {
                NavigationStack(path: $path) {
                    Text("Root")
                        .navigationDestination(for: Int.self) { number in Text("\\(number)") }
                }
            }
        }
        """))
        let node = try #require(rendered(session.outcome))
        #expect(depth(of: node) == maximumPushedScreens)
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func aFastStreamOfPushesPopsAndSwappedItemsStaysOneLevelDeep() async throws {
        let start = ContinuousClock.now
        let session = try #require(navigationSession("""
        struct Item: Hashable {
            let number: Int
        }

        struct ContentView: View {
            @State private var showing = false
            @State private var selected: Item?

            var body: some View {
                NavigationStack {
                    VStack {
                        Button("Toggle") { showing.toggle() }
                        Button("Flip") { selected = Item(number: (selected?.number ?? 0) % 2 + 1) }
                    }
                    .navigationDestination(isPresented: $showing) {
                        Button("Toggle shown") { showing.toggle() }
                    }
                    .navigationDestination(item: $selected) { item in
                        Button("Flip \\(item.number)") { selected = Item(number: item.number % 2 + 1) }
                    }
                }
            }
        }
        """))
        var node = try #require(rendered(session.outcome))
        let toggle = try #require(buttonAction(titled: "Toggle", in: node))
        for round in 0..<300 {
            node = try #require(rendered(await session.handle([.action(toggle)])))
            #expect(depth(of: node) == (round.isMultiple(of: 2) ? 1 : 0))
        }
        let flip = try #require(buttonAction(titled: "Flip", in: node))
        node = try #require(rendered(await session.handle([.action(flip)])))
        let serial = try #require(topScreen(of: node)?.int(2))
        for _ in 0..<300 {
            let shown = try #require(topScreen(of: node))
            let flipShown = try #require(buttonAction(titled: "Flip ", in: shown))
            node = try #require(rendered(await session.handle([.action(flipShown)])))
            #expect(depth(of: node) == 1)
            #expect(topScreen(of: node)?.int(2) == serial)
        }
        #expect(ContinuousClock.now - start < .seconds(10))
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func stacksNestedInsideStateDrivenScreensStopAtTheLimit() throws {
        func program(_ depth: Int) -> String {
            String(repeating: "NavigationStack { Text(\"a\").navigationDestination(isPresented: .constant(true)) { ", count: depth)
                + "Text(\"deep\")" + String(repeating: " } }", count: depth)
        }
        let atLimit = try #require(navigationSession("struct ContentView: View {\n    var body: some View {\n        \(program(maximumCostlyContainerNesting))\n    }\n}"))
        #expect(rendered(atLimit.outcome) != nil)
        #expect(atLimit.close() == LeakReport(liveObjects: 0, liveBytes: 0))
        let pastLimit = try #require(navigationSession("struct ContentView: View {\n    var body: some View {\n        \(program(maximumCostlyContainerNesting + 1))\n    }\n}"))
        guard case .trapped(let trap) = pastLimit.outcome else {
            Issue.record("expected the nesting limit to trap")
            return
        }
        #expect(trap.cause == .containersNestedTooDeeply)
        #expect(pastLimit.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func aDestinationForDeclaredInsideAShownScreenDraws() throws {
        let session = try #require(navigationSession("""
        struct ContentView: View {
            var body: some View {
                NavigationStack {
                    Text("Root")
                        .navigationDestination(isPresented: .constant(true)) {
                            Text("Shown")
                                .navigationDestination(for: Int.self) { number in Text("\\(number)") }
                                .navigationDestination(isPresented: .constant(true)) { Text("Inner") }
                        }
                }
            }
        }
        """))
        let node = try #require(rendered(session.outcome))
        #expect(depth(of: node) == 2)
        #expect(texts(in: node).contains("Inner"))
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func aValueLinkInsideAShownScreenWithItsDestinationThereStopsAsAReorder() async throws {
        let session = try #require(navigationSession("""
        struct ContentView: View {
            @State private var showing = false

            var body: some View {
                NavigationStack {
                    Button("Show") { showing = true }
                        .navigationDestination(isPresented: $showing) {
                            NavigationLink("Number", value: 1)
                                .navigationDestination(for: Int.self) { number in Text("Number \\(number)") }
                        }
                }
            }
        }
        """))
        var node = try #require(rendered(session.outcome))
        let show = try #require(buttonAction(titled: "Show", in: node))
        node = try #require(rendered(await session.handle([.action(show)])))
        let screen = try #require(topScreen(of: node))
        let link = try #require(pushActions(in: screen).first)
        #expect(reorderTrap(await session.handle([.action(link)])))
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test(arguments: ["root", "inside"])
    func closingALowerDestinationInCodeWhileAHigherOneIsShownStops(owner: String) async throws {
        let secondState = owner == "root" ? "" : "@State private var second = false"
        let rootState = owner == "root" ? "@State private var second = false" : ""
        let firstArguments = owner == "root" ? "first: $first, second: $second" : "first: $first"
        let firstFields = owner == "root" ? "@Binding var first: Bool\n    @Binding var second: Bool" : "@Binding var first: Bool"
        let session = try #require(navigationSession("""
        struct First: View {
            \(firstFields)
            \(secondState)

            var body: some View {
                Button("Show second") { second = true }
                    .navigationDestination(isPresented: $second) {
                        Button("Hide first") { first = false }
                    }
            }
        }

        struct ContentView: View {
            @State private var first = false
            \(rootState)

            var body: some View {
                NavigationStack {
                    Button("Show first") { first = true }
                        .navigationDestination(isPresented: $first) { First(\(firstArguments)) }
                }
            }
        }
        """))
        var node = try #require(rendered(session.outcome))
        let showFirst = try #require(buttonAction(titled: "Show first", in: node))
        node = try #require(rendered(await session.handle([.action(showFirst)])))
        let showSecond = try #require(buttonAction(titled: "Show second", in: node))
        node = try #require(rendered(await session.handle([.action(showSecond)])))
        #expect(depth(of: node) == 2)
        let hide = try #require(buttonAction(titled: "Hide first", in: node))
        #expect(reorderTrap(await session.handle([.action(hide)])))
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test(arguments: ["split", "sheet", "list"])
    func aStateDrivenPushWithNoStackToTakeItStops(place: String) async throws {
        let body: String
        switch place {
        case "split": body = "NavigationSplitView { Shower() } detail: { Text(\"Empty\") }"
        case "sheet": body = "NavigationStack { Text(\"Root\").sheet(isPresented: .constant(true)) { Shower() } }"
        default: body = "NavigationStack { List { Shower() } }"
        }
        let session = try #require(navigationSession("""
        struct Shower: View {
            @State private var showing = \(place == "sheet")

            var body: some View {
                Button("Show") { showing = true }
                    .navigationDestination(isPresented: $showing) { Text("Detail") }
            }
        }

        struct ContentView: View {
            var body: some View {
                \(body)
            }
        }
        """))
        if place == "sheet" {
            #expect(reorderTrap(session.outcome))
        } else {
            let node = try #require(rendered(session.outcome))
            let show = try #require(buttonAction(titled: "Show", in: node))
            #expect(reorderTrap(await session.handle([.action(show)])))
        }
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func aViewLeavingWithItsDestinationClosedDropsTheScreen() async throws {
        let session = try #require(navigationSession("""
        struct Holder: View {
            @Binding var shows: Bool

            var body: some View {
                Text("Holder")
                    .navigationDestination(isPresented: $shows) { Text("Pushed") }
            }
        }

        struct ContentView: View {
            @State private var item: Int? = 1
            @State private var shows = false

            var body: some View {
                NavigationStack {
                    VStack {
                        Button("Show") { shows = true }
                        Button("Close both") {
                            item = nil
                            shows = false
                        }
                        if item != nil {
                            Holder(shows: $shows)
                        }
                    }
                }
            }
        }
        """))
        var node = try #require(rendered(session.outcome))
        let show = try #require(buttonAction(titled: "Show", in: node))
        node = try #require(rendered(await session.handle([.action(show)])))
        #expect(depth(of: node) == 1)
        let close = try #require(buttonAction(titled: "Close both", in: node))
        node = try #require(rendered(await session.handle([.action(close)])))
        #expect(depth(of: node) == 0)
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test(arguments: ["Binding(get: { model.shows }, set: { model.shows = $0 })", "$model.shows"])
    func aComputedFlagClosedWithItsViewDropsTheScreen(binding: String) async throws {
        let session = try #require(navigationSession("""
        @Observable
        final class Model {
            var shows = false {
                didSet { print("shows \\(shows)") }
            }
        }

        struct Holder: View {
            @Bindable var model: Model

            var body: some View {
                Text("Holder")
                    .navigationDestination(isPresented: \(binding)) { Text("Pushed") }
            }
        }

        struct ContentView: View {
            @State private var model = Model()
            @State private var item: Int? = 1

            var body: some View {
                NavigationStack {
                    VStack {
                        Button("Show") { model.shows = true }
                        Button("Close both") {
                            item = nil
                            model.shows = false
                        }
                        if item != nil {
                            Holder(model: model)
                        }
                    }
                }
            }
        }
        """))
        var node = try #require(rendered(session.outcome))
        let show = try #require(buttonAction(titled: "Show", in: node))
        node = try #require(rendered(await session.handle([.action(show)])))
        #expect(depth(of: node) == 1)
        let close = try #require(buttonAction(titled: "Close both", in: node))
        node = try #require(rendered(await session.handle([.action(close)])))
        #expect(depth(of: node) == 0)
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test(arguments: ["sheet", "popover", "link", "toolbar"])
    func aWantedPushShownOutsideAListRowPushes(place: String) async throws {
        let row: String
        switch place {
        case "sheet": row = "Button(\"Open\") { open = true }.sheet(isPresented: $open) { NavigationStack { Pusher() } }"
        case "popover": row = "Button(\"Open\") { open = true }.popover(isPresented: $open) { NavigationStack { Pusher() } }"
        case "link": row = "NavigationLink(\"Open\") { Pusher() }"
        default: row = "Text(\"Row\").toolbar { ToolbarItem { Pusher() } }"
        }
        let session = try #require(navigationSession("""
        struct Pusher: View {
            @State private var more = false

            var body: some View {
                Button("More") { more = true }
                    .navigationDestination(isPresented: $more) { Text("Detail") }
            }
        }

        struct ContentView: View {
            @State private var open = false

            var body: some View {
                NavigationStack {
                    List { \(row) }
                }
            }
        }
        """))
        var node = try #require(rendered(session.outcome))
        if place == "link" {
            let open = try #require(pushActions(in: node).first)
            node = try #require(rendered(await session.handle([.action(open)])))
        } else if place != "toolbar" {
            let open = try #require(buttonAction(titled: "Open", in: node))
            node = try #require(rendered(await session.handle([.action(open)])))
        }
        let more = try #require(buttonAction(titled: "More", in: node))
        node = try #require(rendered(await session.handle([.action(more)])))
        #expect(texts(in: node).contains("Detail"))
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func siblingStacksShareTheScreensOfOneRender() throws {
        let start = ContinuousClock.now
        let session = try #require(navigationSession("""
        struct Column: View {
            @State private var path: [Int] = Array(0..<256)

            var body: some View {
                NavigationStack(path: $path) {
                    Text("Root")
                        .navigationDestination(for: Int.self) { number in Text("\\(number)") }
                }
            }
        }

        struct ContentView: View {
            var body: some View {
                VStack {
                    ForEach(0..<200) { _ in Column() }
                }
            }
        }
        """))
        guard case .trapped(let trap) = session.outcome else {
            Issue.record("expected the pushed screen limit to stop the program")
            return
        }
        #expect(trap.cause == .navigationTooDeep)
        #expect(ContinuousClock.now - start < .seconds(2))
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test(arguments: [true, false])
    func swappingDestinationsUnderALinkScreenDoesNotDependOnModifierOrder(bFirst: Bool) async throws {
        let a = ".navigationDestination(isPresented: $a) { NavigationLink(\"Deeper\") { Button(\"Swap\") { a = false; b = true } } }"
        let b = ".navigationDestination(isPresented: $b) { Text(\"B\") }"
        let session = try #require(navigationSession("""
        struct ContentView: View {
            @State private var a = false
            @State private var b = false

            var body: some View {
                NavigationStack {
                    Button("Show a") { a = true }
                        \(bFirst ? b : a)
                        \(bFirst ? a : b)
                }
            }
        }
        """))
        var node = try #require(rendered(session.outcome))
        let showA = try #require(buttonAction(titled: "Show a", in: node))
        node = try #require(rendered(await session.handle([.action(showA)])))
        let screen = try #require(topScreen(of: node))
        let deeper = try #require(pushActions(in: screen).first)
        node = try #require(rendered(await session.handle([.action(deeper)])))
        #expect(depth(of: node) == 2)
        let swap = try #require(buttonAction(titled: "Swap", in: node))
        node = try #require(rendered(await session.handle([.action(swap)])))
        #expect(depth(of: node) == 1)
        #expect(texts(in: node).contains("B"))
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    private func writeBack(in node: ViewNode) -> Int? {
        nodes(withAPI: navigationContainerViewAPI, in: node).first { $0.bool(5) == true }?.action(4)
    }

    @Test func writeBacksThatKeepSwappingScreensStop() async throws {
        let session = try #require(navigationSession("""
        @Observable
        final class Flags {
            var x1 = false
            var x2 = true
            var y1 = false
            var y2 = true
        }

        struct ContentView: View {
            @State private var flags = Flags()

            var body: some View {
                HStack {
                    NavigationStack {
                        Button("Kick") {
                            flags.x2 = false
                            flags.x1 = true
                        }
                        .navigationDestination(isPresented: $flags.x1) { Text("X1") }
                        .navigationDestination(isPresented: Binding(get: { flags.x2 }, set: { value in
                            flags.x2 = value
                            flags.y2 = false
                            flags.y1 = true
                            flags.x1 = false
                            flags.x2 = true
                        })) { Text("X2") }
                    }
                    NavigationStack {
                        Text("Y")
                            .navigationDestination(isPresented: $flags.y1) { Text("Y1") }
                            .navigationDestination(isPresented: Binding(get: { flags.y2 }, set: { value in
                                flags.y2 = value
                                flags.x2 = false
                                flags.x1 = true
                                flags.y1 = false
                                flags.y2 = true
                            })) { Text("Y2") }
                    }
                }
            }
        }
        """))
        let node = try #require(rendered(session.outcome))
        let kick = try #require(buttonAction(titled: "Kick", in: node))
        var outcome = await session.handle([.action(kick)])
        var rounds = 0
        while case .rendered(let current) = outcome, let action = writeBack(in: current), rounds < 20 {
            rounds += 1
            outcome = await session.handle([.action(action)])
        }
        guard case .trapped(let trap) = outcome else {
            Issue.record("expected the write-backs to stop, after \(rounds) rounds")
            return
        }
        #expect(trap.cause == .navigationDidNotSettle)
        #expect(rounds <= maximumNavigationWriteBackRounds + 1)
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func aWriteBackSetterThatDismissesStopsCleanlyOrPops() async throws {
        let session = try #require(navigationSession("""
        struct Inner: View {
            @State private var a = true
            @State private var b = false
            @Environment(\\.dismiss) private var dismiss

            var body: some View {
                Text("Inner")
                    .navigationDestination(isPresented: $b) { Text("B") }
                    .navigationDestination(isPresented: Binding(get: { a }, set: { value in
                        a = value
                        dismiss()
                    })) {
                        Button("Swap") {
                            a = false
                            b = true
                        }
                    }
            }
        }

        struct ContentView: View {
            var body: some View {
                NavigationStack {
                    NavigationLink("Open") { Inner() }
                }
            }
        }
        """))
        var node = try #require(rendered(session.outcome))
        let open = try #require(pushActions(in: node).first)
        node = try #require(rendered(await session.handle([.action(open)])))
        let swap = try #require(buttonAction(titled: "Swap", in: node))
        var outcome = await session.handle([.action(swap)])
        if case .rendered(let current) = outcome, let action = writeBack(in: current) {
            outcome = await session.handle([.action(action)])
        }
        switch outcome {
        case .rendered(let current):
            #expect((depth(of: current) ?? 0) <= 3)
        case .trapped(let trap):
            #expect(trap.cause != nil)
        default:
            Issue.record("unexpected outcome \(outcome)")
        }
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func aSecondPresentationPassKeepsTheScreenCount() async throws {
        let session = try #require(navigationSession("""
        struct Owner: View {
            @Binding var first: Bool

            var body: some View {
                Text("Owner").sheet(isPresented: $first) { Text("First") }
            }
        }

        struct ContentView: View {
            @State private var path: [Int] = Array(0..<150)
            @State private var showsOwner = true
            @State private var first = true
            @State private var second = false

            var body: some View {
                NavigationStack(path: $path) {
                    VStack {
                        if showsOwner {
                            Owner(first: $first)
                        }
                        Button("Swap sheets") {
                            showsOwner = false
                            second = true
                        }
                        .sheet(isPresented: $second) { Text("Second") }
                    }
                    .navigationDestination(for: Int.self) { number in Text("\\(number)") }
                }
            }
        }
        """))
        var node = try #require(rendered(session.outcome))
        #expect(depth(of: node) == 150)
        let swap = try #require(buttonAction(titled: "Swap sheets", in: node))
        node = try #require(rendered(await session.handle([.action(swap)])))
        #expect(depth(of: node) == 150)
        #expect(texts(in: node).contains("Second"))
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func anActionWithTwoAnimationGroupsKeepsTheScreenCount() async throws {
        let session = try #require(navigationSession("""
        struct ContentView: View {
            @State private var path: [Int] = Array(0..<200)
            @State private var wide = false
            @State private var tall = false

            var body: some View {
                NavigationStack(path: $path) {
                    VStack {
                        Button("Change") {
                            withAnimation { wide.toggle() }
                            tall.toggle()
                        }
                        Text("\\(wide) \\(tall)")
                    }
                    .navigationDestination(for: Int.self) { number in Text("\\(number)") }
                }
            }
        }
        """))
        var node = try #require(rendered(session.outcome))
        let change = try #require(buttonAction(titled: "Change", in: node))
        node = try #require(rendered(await session.handle([.action(change)])))
        #expect(depth(of: node) == 200)
        #expect(!session.takeIntermediateSteps().isEmpty)
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func nestedStacksOfSelfPresentingPagesStopAtTheScreensOfOneRender() throws {
        let start = ContinuousClock.now
        let session = try #require(navigationSession("""
        struct Page: View {
            let level: Int
            let tier: Int
            @State private var next = true

            var body: some View {
                VStack {
                    Text("Page \\(level) of tier \\(tier)")
                    if tier < 3 {
                        NavigationStack { Page(level: 0, tier: tier + 1) }
                    }
                }
                .navigationDestination(isPresented: $next) {
                    if level < 250 {
                        Page(level: level + 1, tier: tier)
                    }
                }
            }
        }

        struct ContentView: View {
            var body: some View {
                NavigationStack { Page(level: 0, tier: 1) }
            }
        }
        """))
        guard case .trapped(let trap) = session.outcome else {
            Issue.record("expected the pushed screen limit to stop the program")
            return
        }
        #expect(trap.cause == .navigationTooDeep)
        #expect(ContinuousClock.now - start < .seconds(2))
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }
}
}

@Test(arguments: [
    "List { Text(\"a\").sheet(isPresented: .constant(false)) { NavigationStack { Text(\"b\").navigationDestination(isPresented: .constant(false)) { Text(\"c\") } } } }",
    "List { NavigationLink(\"a\") { Text(\"b\").navigationDestination(isPresented: .constant(false)) { Text(\"c\") } } }",
    "List { Text(\"a\").navigationDestination(for: Int.self) { _ in Text(\"b\").navigationDestination(isPresented: .constant(false)) { Text(\"c\") } } }",
])
func aStateDrivenDestinationShownOutsideAListRowIsAccepted(content: String) {
    let source = "import SwiftUI\n\nstruct ContentView: View {\n    var body: some View {\n        NavigationStack { \(content) }\n    }\n}\n"
    guard case .compiled = compileProgram(source: source) else {
        Issue.record("rejected \(content): \(runProgram(source: source).outcome)")
        return
    }
}

extension OneAtATimeOnTheMainActor {
@MainActor
@Suite(.serialized)
struct RefusedLinkTests {
    private func takenCases(in root: ViewNode) -> [Int]? {
        nodes(withAPI: navigationContainerViewAPI, in: root).first?.integers(navigationTakenCasesArgument)
    }

    private func linkCases(in root: ViewNode) -> [Int?] {
        nodes(withAPI: navigationLinkViewAPI, in: root).map { $0.int(navigationLinkEntryCaseArgument) }
    }

    @Test func aStackListsTheValueCasesItsDestinationsTakeAfterEachRender() async throws {
        let session = try #require(navigationSession("""
        struct ContentView: View {
            @State private var enabled = false

            var body: some View {
                NavigationStack {
                    VStack {
                        NavigationLink("Go", value: 1)
                        NavigationLink("Word", value: "word")
                        NavigationLink("Plain") { Text("Plain screen") }
                        Button("Toggle") { enabled.toggle() }
                        if enabled {
                            Text("on").navigationDestination(for: Int.self) { number in Text("Screen \\(number)") }
                        }
                    }
                }
            }
        }
        """))
        let first = try #require(rendered(session.outcome))
        #expect(takenCases(in: first) == [])
        let cases = linkCases(in: first)
        #expect(cases.count == 3)
        #expect(cases[2] == navigationLinkEntryCase)
        let numberCase = try #require(cases[0])
        #expect(numberCase != navigationLinkEntryCase && cases[1] != numberCase)
        let toggle = try #require(buttonAction(titled: "Toggle", in: first))
        let enabled = try #require(rendered(await session.handle([.action(toggle)])))
        #expect(takenCases(in: enabled) == [numberCase])
        let disabled = try #require(rendered(await session.handle([.action(toggle)])))
        #expect(takenCases(in: disabled) == [])
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func aStackListsEachTakenCaseOnceHoweverManyDestinationsDeclareIt() throws {
        let session = try #require(navigationSession("""
        struct ContentView: View {
            var body: some View {
                NavigationStack {
                    VStack {
                        ForEach(0..<50) { row in
                            Text("Row \\(row)").navigationDestination(for: Int.self) { number in Text("Screen \\(number)") }
                        }
                        Text("Words").navigationDestination(for: String.self) { word in Text(word) }
                    }
                }
            }
        }
        """))
        let root = try #require(rendered(session.outcome))
        #expect(takenCases(in: root)?.count == 2)
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func aPathStackTakesOnlyItsElementTypeEvenWithADestinationForAnother() throws {
        let session = try #require(navigationSession("""
        struct ContentView: View {
            @State private var path: [Int] = []

            var body: some View {
                NavigationStack(path: $path) {
                    VStack {
                        NavigationLink("Number", value: 1)
                        NavigationLink("Text", value: "text")
                    }
                    .navigationDestination(for: String.self) { text in Text(text) }
                    .navigationDestination(for: Int.self) { number in Text("Screen \\(number)") }
                }
            }
        }
        """))
        let root = try #require(rendered(session.outcome))
        let cases = linkCases(in: root)
        #expect(takenCases(in: root) == [cases[0]].compactMap { $0 })
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }
}
}
