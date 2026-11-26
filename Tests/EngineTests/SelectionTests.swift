import Engine
import EngineBytecode
import EngineVM
import Foundation
import Testing

private func selectionSession(_ body: String) -> ProgramSession? {
    guard case .compiled(let compiled) = compileProgram(source: "import SwiftUI\n\n" + body) else { return nil }
    return ProgramSession(compiled)
}

private func rendered(_ outcome: ViewOutcome) -> ViewNode? {
    if case .rendered(let node) = outcome { return node }
    return nil
}

private let nestedPickers = """
struct Nest: View {
    let depth: Int
    @State private var choice = 0

    var body: some View {
        Picker("p", selection: $choice) {
            Text("a").tag(0)
            if depth > 0 {
                Nest(depth: depth - 1)
            }
        }
        .pickerStyle(.inline)
    }
}

struct ContentView: View {
    var body: some View { Nest(depth: DEPTH) }
}
"""

@Test func pickersNestedThroughChildViewsStopAtTheLimit() throws {
    let atLimit = try #require(selectionSession(nestedPickers.replacingOccurrences(of: "DEPTH", with: "\(maximumCostlyContainerNesting - 1)")))
    #expect(rendered(atLimit.outcome) != nil)
    #expect(atLimit.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    let pastLimit = try #require(selectionSession(nestedPickers.replacingOccurrences(of: "DEPTH", with: "\(maximumCostlyContainerNesting)")))
    guard case .trapped(let trap) = pastLimit.outcome else {
        Issue.record("expected the nesting limit to trap")
        return
    }
    #expect(trap.reason == TrapReason.containersNestedTooDeeply.message)
    #expect(pastLimit.close() == LeakReport(liveObjects: 0, liveBytes: 0))
}

private let presentationLayerAPI = -32

@Test func anAlertWithAnErrorNamesTheErrorAsTheReason() throws {
    let source = try String(contentsOf: URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        .appending(path: "Conformance/Rejected/alert-with-an-error.swift"), encoding: .utf8)
    guard case .rejected(let diagnostics) = compileProgram(source: source) else {
        Issue.record("the alert with an error was not rejected")
        return
    }
    let alert = try #require(diagnostics.first { $0.line == 12 })
    #expect(alert.item.contains("error:"), "reason: \(alert.item)")
    #expect(!alert.item.contains("deprecates"), "reason: \(alert.item)")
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

private func texts(in root: ViewNode) -> [String] {
    var found: [String] = []
    func visit(_ node: ViewNode) {
        for argument in node.arguments {
            switch argument {
            case .string(let text)?: found.append(text)
            case .int(let number)? where node.api == -1: found.append("\(number)")
            case .view(let child)?: visit(child)
            case .views(let children)?: children.forEach(visit)
            default: continue
            }
        }
    }
    visit(root)
    return found
}

private func boolBindingIDs(in root: ViewNode) -> [Int] {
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

private func action(labeled label: String, in root: ViewNode) -> Int? {
    var found: Int?
    func visit(_ node: ViewNode) {
        let ownTexts = node.arguments.compactMap { argument -> String? in
            switch argument {
            case .string(let text)?: text
            case .view(let child)? where child.api == -1: texts(in: child).joined()
            default: nil
            }
        }
        if node.api == navigationLinkViewAPI, texts(in: node).contains(label) {
            found = node.action(1)
        } else if ownTexts.contains(label), let id = node.arguments.compactMap({ argument -> Int? in
            if case .action(let id)? = argument { return id }
            return nil
        }).first {
            found = id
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

private func innermostAction(around label: String, in root: ViewNode) -> Int? {
    var found: Int?
    func visit(_ node: ViewNode) {
        guard texts(in: node).contains(label) else { return }
        for argument in node.arguments {
            if case .action(let id)? = argument { found = id }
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

private func layers(in root: ViewNode) -> [ViewNode] {
    nodes(withAPI: presentationLayerAPI, in: root)
}

@MainActor
private func press(_ label: String, in session: ProgramSession, after node: ViewNode) async throws -> ViewNode {
    let id = try #require(action(labeled: label, in: node), "no button \(label)")
    return try #require(rendered(await session.handle([.action(id)])))
}

extension OneAtATimeOnTheMainActor {
@MainActor
@Suite(.serialized)
struct PresentationSessionTests {
    @Test func aSheetBuildsItsContentOnlyWhilePresentedAndStartsFreshEachTime() async throws {
        let session = try #require(selectionSession("""
        struct Counter: View {
            @Environment(\\.dismiss) private var dismiss
            @State private var count = 0

            var body: some View {
                VStack {
                    Text("Count \\(count)")
                    Button("Add") { count += 1 }
                    Button("Done") { dismiss() }
                }
            }
        }

        struct ContentView: View {
            @State private var isShowing = false

            var body: some View {
                Button("Show") { isShowing = true }
                    .sheet(isPresented: $isShowing) { Counter() }
            }
        }
        """))
        var node = try #require(rendered(session.outcome))
        #expect(layers(in: node).isEmpty)
        #expect(!texts(in: node).contains("Count "))
        node = try await press("Show", in: session, after: node)
        #expect(layers(in: node).count == 1)
        node = try await press("Add", in: session, after: node)
        node = try await press("Add", in: session, after: node)
        #expect(texts(in: layers(in: node)[0]).contains("2"))
        node = try await press("Done", in: session, after: node)
        #expect(layers(in: node).isEmpty)
        node = try await press("Show", in: session, after: node)
        #expect(texts(in: layers(in: node)[0]).contains("0"))
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func dismissInsideASheetWithAComputedBindingRunsItsSetter() async throws {
        let session = try #require(selectionSession("""
        struct Editor: View {
            @Environment(\\.dismiss) private var dismiss

            var body: some View {
                Button("Done") { dismiss() }
            }
        }

        struct ContentView: View {
            @State private var isShowing = false

            var body: some View {
                Button("Show") { isShowing = true }
                    .sheet(isPresented: Binding(get: { isShowing }, set: { value in
                        print("set \\(value)")
                        isShowing = value
                    })) { Editor() }
            }
        }
        """))
        var node = try #require(rendered(session.outcome))
        node = try await press("Show", in: session, after: node)
        #expect(layers(in: node).count == 1)
        node = try await press("Done", in: session, after: node)
        #expect(layers(in: node).isEmpty)
        #expect(session.takeOutput() == "set false\n")
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func dismissPopsAPushedScreenInASheetBeforeItClosesTheSheet() async throws {
        let session = try #require(selectionSession("""
        struct Closer: View {
            @Environment(\\.dismiss) private var dismiss
            let name: String

            var body: some View {
                Button("Close \\(name)") { dismiss() }
            }
        }

        struct ContentView: View {
            @State private var isShowing = true

            var body: some View {
                Text("Main \\(isShowing)")
                    .sheet(isPresented: $isShowing) {
                        NavigationStack {
                            VStack {
                                Closer(name: "root")
                                NavigationLink("Push") { Closer(name: "pushed") }
                            }
                        }
                    }
            }
        }
        """))
        var node = try #require(rendered(session.outcome))
        node = try await press("Push", in: session, after: node)
        #expect(nodes(withAPI: navigationContainerViewAPI, in: node).first?.int(2) == 1)
        node = try await press("Close pushed", in: session, after: node)
        #expect(layers(in: node).count == 1)
        #expect(nodes(withAPI: navigationContainerViewAPI, in: node).first?.int(2) == 0)
        node = try await press("Close root", in: session, after: node)
        #expect(layers(in: node).isEmpty)
        #expect(texts(in: node).contains("false"))
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func aSheetPresentedFromASheetClosesOnItsOwn() async throws {
        let session = try #require(selectionSession("""
        struct Inner: View {
            @Environment(\\.dismiss) private var dismiss

            var body: some View {
                Button("Close inner") { dismiss() }
            }
        }

        struct Outer: View {
            @State private var showsInner = false

            var body: some View {
                Button("Open inner") { showsInner = true }
                    .sheet(isPresented: $showsInner) { Inner() }
            }
        }

        struct ContentView: View {
            @State private var showsOuter = true

            var body: some View {
                Text("Main")
                    .sheet(isPresented: $showsOuter) { Outer() }
            }
        }
        """))
        var node = try #require(rendered(session.outcome))
        #expect(layers(in: node).count == 1)
        node = try await press("Open inner", in: session, after: node)
        let opened = layers(in: node)
        #expect(opened.map { $0.int(1) } == [0, 1], "levels \(opened.map { $0.int(1) })")
        node = try await press("Close inner", in: session, after: node)
        #expect(layers(in: node).count == 1)
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func anItemSheetFollowsItsItemAndClosesByClearingIt() async throws {
        let session = try #require(selectionSession("""
        struct Photo: Identifiable {
            let id: Int
            let name: String
        }

        struct Detail: View {
            let photo: Photo
            @State private var likes = 0

            var body: some View {
                VStack {
                    Text("\\(photo.name) \\(likes)")
                    Button("Like") { likes += 1 }
                }
            }
        }

        struct ContentView: View {
            @State private var selected: Photo?

            var body: some View {
                VStack {
                    Button("First") { selected = Photo(id: 1, name: "first") }
                    Button("Second") { selected = Photo(id: 2, name: "second") }
                    Button("Clear") { selected = nil }
                }
                .sheet(item: $selected) { photo in
                    VStack {
                        Detail(photo: photo)
                        Button("Second") { selected = Photo(id: 2, name: "second") }
                    }
                }
            }
        }
        """))
        var node = try #require(rendered(session.outcome))
        node = try await press("First", in: session, after: node)
        node = try await press("Like", in: session, after: node)
        #expect(texts(in: layers(in: node)[0]).contains(" "))
        #expect(texts(in: layers(in: node)[0]).contains("first"))
        let liked = texts(in: layers(in: node)[0])
        #expect(liked.contains("1"))
        let second = try #require(action(labeled: "Second", in: layers(in: node)[0]))
        node = try #require(rendered(await session.handle([.action(second)])))
        let switched = texts(in: layers(in: node)[0])
        #expect(switched.contains("second"))
        #expect(switched.contains("0"))
        let close = try #require(layers(in: node).first).action(3)
        node = try #require(rendered(await session.handle([.action(close)])))
        #expect(layers(in: node).isEmpty)
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test(arguments: [("Character", "Letter(id: \"a\")", "String(item.id)", "a"), ("Substring", "Letter(id: \"one two\".prefix(3))", "item.id", "one")])
    func aSheetWhoseItemHasATextIDShowsItsContent(idType: String, item: String, title: String, expected: String) async throws {
        let session = try #require(selectionSession("""
        struct Letter: Identifiable {
            let id: \(idType)
        }

        struct ContentView: View {
            @State private var shown: Letter? = nil

            var body: some View {
                Button("Show") { shown = \(item) }
                    .sheet(item: $shown) { item in
                        Text(\(title))
                    }
            }
        }
        """))
        var node = try #require(rendered(session.outcome))
        node = try await press("Show", in: session, after: node)
        #expect(texts(in: try #require(layers(in: node).first)).contains(expected))
        let close = try #require(layers(in: node).first).action(3)
        node = try #require(rendered(await session.handle([.action(close)])))
        #expect(layers(in: node).isEmpty)
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func anAlertActionRunsBeforeTheAlertCloses() async throws {
        let session = try #require(selectionSession("""
        struct ContentView: View {
            @State private var isAsking = true
            @State private var answer = "none"

            var body: some View {
                Text("Answer \\(answer)")
                    .alert("Delete?", isPresented: $isAsking) {
                        Button("Delete", role: .destructive) {
                            answer = "deleted while \\(isAsking)"
                            print(answer)
                        }
                        Button("Cancel", role: .cancel) { }
                    } message: {
                        Text("This cannot be undone.")
                    }
            }
        }
        """))
        var node = try #require(rendered(session.outcome))
        let layer = try #require(layers(in: node).first)
        #expect(layer.int(0) == 1)
        #expect(texts(in: layer).contains("This cannot be undone."))
        #expect(layer.bool(7) == true)
        let delete = try #require(action(labeled: "Delete", in: layer))
        node = try #require(rendered(await session.handle([.action(delete), .action(layer.action(3))])))
        #expect(layers(in: node).isEmpty)
        #expect(session.takeOutput() == "deleted while true\n")
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func onlyTheFirstOfTwoSheetsPresentedAtOnceIsBuilt() async throws {
        let session = try #require(selectionSession("""
        struct ContentView: View {
            @State private var first = true
            @State private var second = true

            var body: some View {
                VStack {
                    Text("A").sheet(isPresented: $first) { Text("First sheet") }
                    Text("B").sheet(isPresented: $second) { Text("Second sheet") }
                }
            }
        }
        """))
        let node = try #require(rendered(session.outcome))
        let shown = layers(in: node)
        #expect(shown.count == 1)
        #expect(texts(in: shown[0]).contains("First sheet"))
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func anOpenSheetKeepsItsLevelWhenAnEarlierPresentationAsksForIt() async throws {
        let session = try #require(selectionSession("""
        struct Editor: View {
            @Binding var asking: Bool
            @State private var count = 0

            var body: some View {
                VStack {
                    Text("Count \\(count)")
                    Button("Add") { count += 1 }
                    Button("Ask") { asking = true }
                }
            }
        }

        struct ContentView: View {
            @State private var asking = false
            @State private var editing = false

            var body: some View {
                VStack {
                    Text("Base").alert("Note", isPresented: $asking) { }
                    Button("Edit") { editing = true }
                        .sheet(isPresented: $editing, onDismiss: { print("sheet dismissed") }) { Editor(asking: $asking) }
                }
            }
        }
        """))
        var node = try #require(rendered(session.outcome))
        node = try await press("Edit", in: session, after: node)
        node = try await press("Add", in: session, after: node)
        node = try await press("Ask", in: session, after: node)
        let shown = layers(in: node)
        #expect(shown.count == 1)
        #expect(shown.first?.int(0) == 0, "the sheet was replaced by the alert")
        #expect(texts(in: shown.first ?? node).contains("1"))
        let presenters = nodes(withAPI: -31, in: node)
        #expect(presenters.map { $0.bool(1) } == [false, true])
        let closeSheet = try #require(shown.first).action(3)
        node = try #require(rendered(await session.handle([.action(closeSheet)])))
        let afterClose = layers(in: node)
        #expect(afterClose.count == 1)
        #expect(afterClose.first?.int(0) == 1, "the waiting alert did not show once the sheet closed")
        #expect(session.takeOutput() == "")
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func aWaitingAlertShowsWhenTheSheetThatHeldItsLevelLeavesTheTree() async throws {
        let session = try #require(selectionSession("""
        struct ContentView: View {
            @State private var editing = true
            @State private var showsEditor = true
            @State private var asking = false

            var body: some View {
                VStack {
                    Text("Base").alert("Note", isPresented: $asking) { Button("OK") { } }
                    if showsEditor {
                        Text("E").sheet(isPresented: $editing) {
                            Button("Go") {
                                showsEditor = false
                                asking = true
                            }
                        }
                    }
                }
            }
        }
        """))
        var node = try #require(rendered(session.outcome))
        #expect(layers(in: node).count == 1)
        node = try await press("Go", in: session, after: node)
        let shown = layers(in: node)
        #expect(shown.count == 1, "layers after the sheet left: \(shown.count)")
        #expect(shown.first?.int(0) == 1)
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func sheetsPresentedFromSheetsStopAtTheLimit() async throws {
        let program = """
        struct Nest: View {
            let depth: Int
            @State private var isShowing = true

            var body: some View {
                Text("Level \\(depth)")
                    .sheet(isPresented: $isShowing) {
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
        let atLimit = try #require(selectionSession(program.replacingOccurrences(of: "DEPTH", with: "\(maximumCostlyContainerNesting - 1)")))
        #expect(rendered(atLimit.outcome).map { layers(in: $0).count } == maximumCostlyContainerNesting)
        #expect(atLimit.close() == LeakReport(liveObjects: 0, liveBytes: 0))
        let pastLimit = try #require(selectionSession(program.replacingOccurrences(of: "DEPTH", with: "\(maximumCostlyContainerNesting)")))
        guard case .trapped(let trap) = pastLimit.outcome else {
            Issue.record("expected the nesting limit to trap")
            return
        }
        #expect(trap.reason == TrapReason.containersNestedTooDeeply.message)
        #expect(pastLimit.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }
}
}

private let tagAPI = -28

extension OneAtATimeOnTheMainActor {
@MainActor
@Suite(.serialized)
struct SelectionSessionTests {
    @Test func aTabTagAndAListRowWriteTheirValuesAndAListClears() async throws {
        let session = try #require(selectionSession("""
        enum Screen: Hashable {
            case home, search
        }

        struct ContentView: View {
            @State private var screen = Screen.home
            @State private var picked: Int? = nil

            var body: some View {
                VStack {
                    Text("Screen \\(screen == .search) \\(picked ?? -1)")
                    TabView(selection: $screen) {
                        Text("Home").tabItem { Text("H") }.tag(Screen.home)
                        Text("Search").tabItem { Text("S") }.tag(Screen.search)
                    }
                    List(selection: $picked) {
                        Text("Seven").tag(7)
                    }
                }
            }
        }
        """))
        var node = try #require(rendered(session.outcome))
        let tags = nodes(withAPI: tagAPI, in: node)
        #expect(tags.map { $0.bool(1) } == [true, true, true])
        #expect(tags.map { $0.bool(2) } == [true, false, false])
        node = try #require(rendered(await session.handle([.action(tags[1].action(3)), .action(tags[2].action(3))])))
        #expect(texts(in: node).contains("true"))
        #expect(texts(in: node).contains("7"))
        #expect(nodes(withAPI: tagAPI, in: node).map { $0.bool(2) } == [false, true, true])
        let list = try #require(nodes(withAPI: -34, in: node).first)
        node = try #require(rendered(await session.handle([.action(list.action(1))])))
        #expect(texts(in: node).contains("-1"))
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }
}
}

extension OneAtATimeOnTheMainActor {
@MainActor
@Suite(.serialized)
struct SplitViewSessionTests {
    @Test func aSidebarRowSelectsWhatTheDetailShows() async throws {
        let session = try #require(selectionSession("""
        struct User: Identifiable, Hashable {
            let id: Int
            let name: String
        }

        struct ContentView: View {
            @State private var selected: User?
            @State private var noteID: Int?
            let users = [User(id: 1, name: "Ann"), User(id: 2, name: "Bea")]

            var body: some View {
                NavigationSplitView {
                    List(users, selection: $selected) { user in
                        NavigationLink(value: user) { Text(user.name) }
                    }
                    .navigationTitle("Users")
                } content: {
                    List(selection: $noteID) {
                        Text("Note one").tag(1)
                    }
                } detail: {
                    if let selected {
                        NavigationStack {
                            NavigationLink("More about \\(selected.name)") { Text("Details") }
                        }
                    } else {
                        Text("Select a user")
                    }
                }
            }
        }
        """))
        var node = try #require(rendered(session.outcome))
        #expect(texts(in: node).contains("Select a user"))
        let rows = nodes(withAPI: tagAPI, in: node)
        #expect(rows.count == 3)
        node = try #require(rendered(await session.handle([.action(rows[1].action(3))])))
        #expect(nodes(withAPI: tagAPI, in: node).map { $0.bool(2) } == [false, true, false])
        #expect(!texts(in: node).contains("Select a user"))
        #expect(nodes(withAPI: navigationContainerViewAPI, in: node).count == 1)
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func aDestinationLinkInASplitSidebarShowsItsDestinationInTheDetailColumn() async throws {
        let session = try #require(selectionSession("""
        struct Detail: View {
            let name: String
            @State private var taps = 0

            var body: some View {
                Button("\\(name) tapped \\(taps)") { taps += 1 }
                    .navigationTitle(name)
            }
        }

        struct ContentView: View {
            @State private var onlyFirst = false
            let names = ["Ann", "Bea"]

            var body: some View {
                NavigationSplitView {
                    List {
                        Toggle("Only first", isOn: $onlyFirst)
                        ForEach(onlyFirst ? ["Ann"] : names, id: \\.self) { name in
                            NavigationLink {
                                Detail(name: name)
                            } label: {
                                Text(name)
                            }
                        }
                        NavigationLink("Settings", destination: { Text("Settings page") })
                    }
                    .navigationTitle("People")
                } detail: {
                    Text("Select a person")
                }
            }
        }
        """))
        var node = try #require(rendered(session.outcome))
        #expect(texts(in: node).contains("Select a person"))
        var rows = nodes(withAPI: tagAPI, in: node)
        #expect(rows.count == 3)
        #expect(rows.map { $0.bool(2) } == [false, false, false])
        node = try #require(rendered(await session.handle([.action(rows[0].action(3))])))
        #expect(!texts(in: node).contains("Select a person"))
        #expect(texts(in: node).joined().contains("Ann tapped 0"))
        #expect(nodes(withAPI: tagAPI, in: node).map { $0.bool(2) } == [true, false, false])
        let tap = try #require(action(labeled: "Ann tapped 0", in: node))
        node = try #require(rendered(await session.handle([.action(tap)])))
        #expect(texts(in: node).joined().contains("Ann tapped 1"))
        rows = nodes(withAPI: tagAPI, in: node)
        node = try #require(rendered(await session.handle([.action(rows[1].action(3))])))
        #expect(texts(in: node).joined().contains("Bea tapped 0"))
        #expect(!texts(in: node).joined().contains("Ann tapped 1"))
        rows = nodes(withAPI: tagAPI, in: node)
        node = try #require(rendered(await session.handle([.action(rows[0].action(3))])))
        #expect(texts(in: node).joined().contains("Ann tapped 0"))
        rows = nodes(withAPI: tagAPI, in: node)
        node = try #require(rendered(await session.handle([.action(rows[2].action(3))])))
        #expect(texts(in: node).contains("Settings page"))
        #expect(nodes(withAPI: tagAPI, in: node).map { $0.bool(2) } == [false, false, true])
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func aSidebarLinkKeepsItsActionWhenItsDestinationIsShown() async throws {
        let session = try #require(selectionSession("""
        struct Detail: View {
            let name: String
            @State private var taps = 0

            var body: some View {
                VStack {
                    Text("Detail for \\(name)")
                    Button("Tap") { taps += 1 }
                }
                .onAppear { print("appear") }
                .navigationTitle(name)
            }
        }

        struct ContentView: View {
            let names = ["Ann", "Bea"]

            var body: some View {
                NavigationSplitView {
                    List {
                        ForEach(names, id: \\.self) { name in
                            NavigationLink {
                                Detail(name: name)
                            } label: {
                                Text(name)
                            }
                        }
                    }
                } detail: {
                    Text("Select a person")
                }
            }
        }
        """))
        var node = try #require(rendered(session.outcome))
        let before = nodes(withAPI: tagAPI, in: node).map { $0.action(3) }
        node = try #require(rendered(await session.handle([.action(before[0])])))
        #expect(texts(in: node).joined().contains("Detail for Ann"))
        let selected = nodes(withAPI: tagAPI, in: node)
        #expect(selected.map { $0.action(3) } == before)
        #expect(selected.map { $0.bool(4) } == [true, true])
        node = try #require(rendered(await session.handle([.action(before[1])])))
        #expect(texts(in: node).joined().contains("Detail for Bea"))
        #expect(nodes(withAPI: tagAPI, in: node).map { $0.action(3) } == before)
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func aSidebarLinkFollowsItsRowWhenRowsAreRemovedReorderedOrReidentified() async throws {
        let session = try #require(selectionSession("""
        struct Detail: View {
            let name: String
            @State private var taps = 0

            var body: some View {
                Button("\\(name) tapped \\(taps)") { taps += 1 }
            }
        }

        struct Person {
            let name: String
            let version: Int
        }

        struct ContentView: View {
            @State private var onlyFirst = false
            @State private var reversed = false
            @State private var version = 0

            var people: [Person] {
                let all = [Person(name: "Ann", version: version), Person(name: "Bea", version: version)]
                let shown = onlyFirst ? [all[0]] : all
                return reversed ? Array(shown.reversed()) : shown
            }

            var body: some View {
                NavigationSplitView {
                    List {
                        Toggle("Only first", isOn: $onlyFirst)
                        Toggle("Reversed", isOn: $reversed)
                        Button("Bump") { version += 1 }
                        ForEach(people, id: \\.name) { person in
                            NavigationLink {
                                Detail(name: person.name)
                            } label: {
                                Text(person.name)
                            }
                        }
                    }
                } detail: {
                    Text("Select a person")
                }
            }
        }
        """))
        var node = try #require(rendered(session.outcome))
        var rows = nodes(withAPI: tagAPI, in: node)
        node = try #require(rendered(await session.handle([.action(rows[1].action(3))])))
        let tap = try #require(action(labeled: "Bea tapped 0", in: node))
        node = try #require(rendered(await session.handle([.action(tap)])))
        #expect(texts(in: node).joined().contains("Bea tapped 1"))
        let toggles = boolBindingIDs(in: node)
        try #require(toggles.count == 2)
        let reverse = toggles[1]
        node = try #require(rendered(await session.handle([.write(reverse, .bool(true))])))
        rows = nodes(withAPI: tagAPI, in: node)
        #expect(rows.map { $0.bool(2) } == [true, false])
        #expect(texts(in: node).joined().contains("Bea tapped 1"))
        let onlyFirst = toggles[0]
        node = try #require(rendered(await session.handle([.write(onlyFirst, .bool(true))])))
        #expect(texts(in: node).contains("Select a person"))
        #expect(nodes(withAPI: tagAPI, in: node).map { $0.bool(2) } == [false])
        node = try #require(rendered(await session.handle([.write(onlyFirst, .bool(false))])))
        #expect(texts(in: node).contains("Select a person"))
        #expect(nodes(withAPI: tagAPI, in: node).map { $0.bool(2) } == [false, false])
        rows = nodes(withAPI: tagAPI, in: node)
        node = try #require(rendered(await session.handle([.action(rows[1].action(3))])))
        #expect(texts(in: node).joined().contains("Ann tapped 0"))
        let bump = try #require(action(labeled: "Bump", in: node))
        node = try #require(rendered(await session.handle([.action(bump)])))
        #expect(texts(in: node).joined().contains("Ann tapped 0"))
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func aLinkInAChildViewInsideALinkSelectingSidebarStaysDisabled() throws {
        let session = try #require(selectionSession("""
        struct Row: View {
            var body: some View {
                NavigationLink("Nested") { Text("Nested page") }
            }
        }

        struct ContentView: View {
            var body: some View {
                NavigationSplitView {
                    List {
                        NavigationLink("Direct") { Text("Direct page") }
                        Row()
                    }
                } detail: {
                    Text("Pick one")
                }
            }
        }
        """))
        let node = try #require(rendered(session.outcome))
        let links = nodes(withAPI: navigationLinkViewAPI, in: node)
        #expect(links.count == 1)
        #expect(links.first?.bool(2) == false)
        #expect(nodes(withAPI: tagAPI, in: node).count == 1)
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func theLandmarksDraftShowsAChosenLandmarkAndTogglesItsFavorite() async throws {
        let draft = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appending(path: "Examples/first-drafts/landmarks.swift")
        let source = try String(contentsOf: draft, encoding: .utf8)
            .replacingOccurrences(of: "@State private var selection: Tab = .featured", with: "@State private var selection: Tab = .list")
            .replacingOccurrences(of: "import SwiftUI\n", with: "")
        let session = try #require(selectionSession(source))
        var node = try #require(rendered(session.outcome))
        #expect(texts(in: node).contains("Select a Landmark"))
        var rows = nodes(withAPI: tagAPI, in: node).filter { texts(in: $0).contains("Silver Salmon Creek") }
        let row = try #require(rows.last)
        node = try #require(rendered(await session.handle([.action(row.action(3))])))
        #expect(!texts(in: node).contains("Select a Landmark"))
        #expect(texts(in: node).joined().contains("About Silver Salmon Creek"))
        let favorite = try #require(innermostAction(around: "Toggle Favorite", in: node))
        node = try #require(rendered(await session.handle([.action(favorite)])))
        rows = nodes(withAPI: tagAPI, in: node).filter { texts(in: $0).contains("Silver Salmon Creek") }
        #expect(rows.last?.bool(2) == true)
        #expect(texts(in: node).joined().contains("About Silver Salmon Creek"))
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func splitViewsNestedThroughChildViewsStopAtTheLimit() throws {
        let program = """
        struct Nest: View {
            let depth: Int

            var body: some View {
                NavigationSplitView {
                    Text("Sidebar")
                } detail: {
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
        let atLimit = try #require(selectionSession(program.replacingOccurrences(of: "DEPTH", with: "\(maximumCostlyContainerNesting - 1)")))
        #expect(rendered(atLimit.outcome) != nil)
        #expect(atLimit.close() == LeakReport(liveObjects: 0, liveBytes: 0))
        let pastLimit = try #require(selectionSession(program.replacingOccurrences(of: "DEPTH", with: "\(maximumCostlyContainerNesting)")))
        guard case .trapped(let trap) = pastLimit.outcome else {
            Issue.record("expected the nesting limit to trap")
            return
        }
        #expect(trap.reason == TrapReason.containersNestedTooDeeply.message)
        #expect(pastLimit.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }
}
}

extension OneAtATimeOnTheMainActor {
@MainActor
@Suite(.serialized)
struct NavigationPathSessionTests {
    @Test func theBackButtonAndDismissRemoveTheLastValueOfThePath() async throws {
        let session = try #require(selectionSession("""
        struct Closer: View {
            @Environment(\\.dismiss) private var dismiss
            let number: Int

            var body: some View {
                Button("Close \\(number)") { dismiss() }
            }
        }

        struct ContentView: View {
            @State private var path: [Int] = [1, 2]

            var body: some View {
                NavigationStack(path: $path) {
                    VStack {
                        Text("Depth \\(path.count)")
                        Button("Push") { path.append(path.count + 1) }
                    }
                    .navigationDestination(for: Int.self) { number in
                        Closer(number: number)
                    }
                }
            }
        }
        """))
        var node = try #require(rendered(session.outcome))
        #expect(nodes(withAPI: navigationContainerViewAPI, in: node).first?.int(2) == 2)
        let back = try #require(nodes(withAPI: navigationContainerViewAPI, in: node).first).action(3)
        node = try #require(rendered(await session.handle([.action(back)])))
        #expect(nodes(withAPI: navigationContainerViewAPI, in: node).first?.int(2) == 1)
        #expect(texts(in: node).contains("1"))
        node = try await press("Close 1", in: session, after: node)
        #expect(nodes(withAPI: navigationContainerViewAPI, in: node).first?.int(2) == 0)
        #expect(texts(in: node).contains("0"))
        node = try await press("Push", in: session, after: node)
        #expect(nodes(withAPI: navigationContainerViewAPI, in: node).first?.int(2) == 1)
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }
}
}

extension OneAtATimeOnTheMainActor {
@MainActor
@Suite(.serialized)
struct PresentedControlTests {
    @Test func controlsInASheetWriteThePresentingViewsState() async throws {
        let session = try #require(selectionSession("""
        struct ContentView: View {
            @State private var isShowing = true
            @State private var isOn = false
            @State private var name = ""
            @State private var level = 1

            var body: some View {
                Text("State \\(isOn) \\(name) \\(level)")
                    .sheet(isPresented: $isShowing) {
                        Form {
                            Toggle("On", isOn: $isOn)
                            TextField("Name", text: $name)
                            Picker("Level", selection: $level) {
                                Text("One").tag(1)
                                Text("Two").tag(2)
                            }
                        }
                    }
            }
        }
        """))
        var node = try #require(rendered(session.outcome))
        let layer = try #require(layers(in: node).first)
        var toggle: Int?
        var field: Int?
        func visit(_ node: ViewNode) {
            for argument in node.arguments {
                switch argument {
                case .boolBinding(let id, _)?: toggle = id
                case .stringBinding(let id, _)?: field = id
                case .view(let child)?: visit(child)
                case .views(let children)?: children.forEach(visit)
                default: continue
                }
            }
        }
        visit(layer)
        let tags = nodes(withAPI: tagAPI, in: layer)
        let toggleID = try #require(toggle)
        let fieldID = try #require(field)
        let events: [ProgramEvent] = [.write(toggleID, .bool(true)), .write(fieldID, .string("Ann")), .action(tags[1].action(3))]
        node = try #require(rendered(await session.handle(events)))
        let shown = texts(in: node)
        #expect(shown.contains("Ann"))
        #expect(shown.contains("2"))
        #expect(nodes(withAPI: tagAPI, in: node).map { $0.bool(2) } == [false, true])
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }
}
}

private let nestedForms = """
import SwiftUI

struct Nest: View {
    let depth: Int
    var body: some View {
        Form {
            Text("level")
            if depth > 0 {
                Nest(depth: depth - 1)
            }
        }
        .formStyle(.grouped)
    }
}

struct ContentView: View {
    var body: some View { Nest(depth: DEPTH) }
}
"""

@Test func formsNestedThroughChildViewsStopAtTheLimit() throws {
    let atLimit = try #require(selectionSession(nestedForms.replacingOccurrences(of: "DEPTH", with: "\(maximumCostlyContainerNesting - 1)")))
    #expect(rendered(atLimit.outcome) != nil)
    #expect(atLimit.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    let pastLimit = try #require(selectionSession(nestedForms.replacingOccurrences(of: "DEPTH", with: "\(maximumCostlyContainerNesting)")))
    guard case .trapped(let trap) = pastLimit.outcome else {
        Issue.record("expected the nesting limit to trap")
        return
    }
    #expect(trap.reason == TrapReason.containersNestedTooDeeply.message)
    #expect(pastLimit.close() == LeakReport(liveObjects: 0, liveBytes: 0))
}
