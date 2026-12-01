import Engine
import EngineBytecode
import EngineHarness
import EngineSwiftUI
import EngineVM
import SwiftUI
import Testing
import ViewSnapshot

private func session(_ body: String, chrome: ProgramChrome) -> ProgramSession? {
    guard case .compiled(let compiled) = compileProgram(source: "import SwiftUI\n\n" + body) else { return nil }
    return ProgramSession(compiled, chrome: chrome)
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

private func depth(of root: ViewNode) -> Int? {
    nodes(withAPI: navigationContainerViewAPI, in: root).first?.int(2)
}

private func topScreen(of root: ViewNode) -> ViewNode? {
    nodes(withAPI: navigationScreenViewAPI, in: root).max { ($0.int(0) ?? 0) < ($1.int(0) ?? 0) }
}

private func buttonAction(titled title: String, in root: ViewNode) -> Int? {
    var best: (id: Int, size: Int)?
    func visit(_ node: ViewNode) {
        if node.api != navigationLinkViewAPI, node.api != navigationContainerViewAPI, node.api != navigationDestinationSiteViewAPI {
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

@MainActor
private func press(_ action: Int?, in session: ProgramSession) async throws -> ViewNode {
    let action = try #require(action)
    return try #require(rendered(await session.handle([.action(action)])))
}

private func link(titled title: String, in root: ViewNode) -> ViewNode? {
    nodes(withAPI: navigationLinkViewAPI, in: root).last { texts(in: $0).contains(title) }
}

private let dismissProgram = """
struct Settings: View {
    @Environment(\\.dismiss) private var dismiss

    var body: some View {
        Button("Dismiss settings") { dismiss() }
    }
}

struct Linked: View {
    @Environment(\\.dismiss) private var dismiss

    var body: some View {
        Button("Dismiss link") { dismiss() }
    }
}

struct ContentView: View {
    @State private var showing = false

    var body: some View {
        NavigationStack {
            VStack {
                Button("Show") { showing = true }
                NavigationLink("Link") { Linked() }
            }
            .navigationDestination(isPresented: $showing) { Settings() }
        }
        .overlay { Text(showing ? "showing" : "hidden") }
    }
}
"""

private let swapProgram = """
struct ContentView: View {
    @State private var a = false
    @State private var b = false

    var body: some View {
        NavigationStack {
            Button("Show a") { a = true }
                .navigationDestination(isPresented: $b) {
                    Button("Back to a") {
                        b = false
                        a = true
                    }
                }
                .navigationDestination(isPresented: $a) {
                    Button("Swap") {
                        a = false
                        b = true
                    }
                }
        }
    }
}
"""

private let nestedLinksProgram = """
struct ContentView: View {
    @State private var showing = false

    var body: some View {
        NavigationStack {
            Button("Show") { showing = true }
                .navigationDestination(isPresented: $showing) {
                    VStack {
                        NavigationLink("First") { Text("First screen") }
                        NavigationLink("Second") { Text("Second screen") }
                    }
                }
        }
    }
}
"""

private let itemProgram = """
struct Item: Hashable {
    let number: Int
}

struct ContentView: View {
    @State private var selected: Item?

    var body: some View {
        NavigationStack {
            Button("Select one") { selected = Item(number: 1) }
                .navigationDestination(item: $selected) { item in
                    VStack {
                        Text("Item \\(item.number)")
                        Button("Same") { selected = Item(number: item.number) }
                        Button("Next") { selected = Item(number: item.number + 1) }
                    }
                }
        }
    }
}
"""

private let disappearingProgram = """
struct ContentView: View {
    @State private var showing = false

    var body: some View {
        NavigationStack {
            Button("Show") { showing = true }
                .navigationDestination(isPresented: $showing) {
                    Button("Close") { showing = false }
                        .onDisappear { print("gone") }
                }
        }
    }
}
"""

private let manyLinksProgram = """
struct ContentView: View {
    var body: some View {
        NavigationStack {
            List(0..<200, id: \\.self) { number in
                NavigationLink("Link \\(number)") { Text("Screen \\(number)") }
            }
        }
    }
}
"""

private func actions(in node: ViewNode) -> [Int] {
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
    visit(node)
    return found
}

extension OneAtATimeOnTheMainActor {
@MainActor
@Suite(.serialized)
struct NativeNavigationTests {
    @Test func aNestedScreensDismissAsksTheHostAndLeavesTheBindingAlone() async throws {
        let session = try #require(session(dismissProgram, chrome: .native))
        var node = try #require(rendered(session.outcome))
        node = try await press(buttonAction(titled: "Show", in: node), in: session)
        #expect(depth(of: node) == 1)
        let serial = try #require(topScreen(of: node)?.int(2))
        node = try await press(buttonAction(titled: "Dismiss settings", in: node), in: session)
        #expect(depth(of: node) == 1)
        #expect(texts(in: node).contains("showing"))
        #expect(session.takeNativeDismissRequests() == [serial])
        #expect(session.takeNativeDismissRequests().isEmpty)
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func aPathScreensDismissStillPopsWithTheNativeSetting() async throws {
        let session = try #require(session(dismissProgram, chrome: .native))
        var node = try #require(rendered(session.outcome))
        node = try await press(link(titled: "Link", in: node)?.action(1), in: session)
        #expect(depth(of: node) == 1)
        node = try await press(buttonAction(titled: "Dismiss link", in: node), in: session)
        #expect(depth(of: node) == 0)
        #expect(session.takeNativeDismissRequests().isEmpty)
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func aContainedSessionDismissesInTheActionAsBefore() async throws {
        let session = try #require(session(dismissProgram, chrome: .contained))
        var node = try #require(rendered(session.outcome))
        node = try await press(buttonAction(titled: "Show", in: node), in: session)
        node = try await press(buttonAction(titled: "Dismiss settings", in: node), in: session)
        #expect(depth(of: node) == 0)
        #expect(texts(in: node).contains("hidden"))
        #expect(session.takeNativeDismissRequests().isEmpty)
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func aThousandSwapsQueueNoWriteBacksWithTheNativeSetting() async throws {
        let session = try #require(session(swapProgram, chrome: .native))
        var node = try #require(rendered(session.outcome))
        node = try await press(buttonAction(titled: "Show a", in: node), in: session)
        for _ in 0..<1_000 {
            node = try await press(buttonAction(titled: "Swap", in: node), in: session)
            node = try await press(buttonAction(titled: "Back to a", in: node), in: session)
        }
        let container = try #require(nodes(withAPI: navigationContainerViewAPI, in: node).first)
        #expect(container.int(2) == 1)
        #expect(container.bool(5) == false)
        #expect(container.int(6) == 0)
        #expect(container.bool(navigationNativeArgument) == true)
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func theSameSwapQueuesAWriteBackWhenContained() async throws {
        let session = try #require(session(swapProgram, chrome: .contained))
        var node = try #require(rendered(session.outcome))
        node = try await press(buttonAction(titled: "Show a", in: node), in: session)
        node = try await press(buttonAction(titled: "Swap", in: node), in: session)
        let container = try #require(nodes(withAPI: navigationContainerViewAPI, in: node).first)
        #expect(container.bool(5) == true)
        #expect(container.int(6) == 1)
        #expect(container.arguments.count == navigationNativeArgument)
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func aLinksCloseFindsItsOwnEntryAndLeavesAnotherScreenAlone() async throws {
        let session = try #require(session(nestedLinksProgram, chrome: .native))
        var node = try #require(rendered(session.outcome))
        node = try await press(buttonAction(titled: "Show", in: node), in: session)
        node = try await press(link(titled: "First", in: node)?.action(1), in: session)
        #expect(depth(of: node) == 2)
        let first = try #require(link(titled: "First", in: node))
        #expect(first.int(5) == topScreen(of: node)?.int(2))
        node = try await press(first.action(6), in: session)
        #expect(depth(of: node) == 1)
        #expect(link(titled: "First", in: node)?.int(5) == -1)
        #expect(link(titled: "First", in: node)?.action(6) == -1)
        node = try await press(link(titled: "Second", in: node)?.action(1), in: session)
        #expect(depth(of: node) == 2)
        node = try await press(first.action(6), in: session)
        #expect(depth(of: node) == 2)
        #expect(texts(in: try #require(topScreen(of: node))).contains("Second screen"))
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func onlyAPushedLinkCarriesACloseAction() async throws {
        let session = try #require(session(manyLinksProgram, chrome: .native))
        var node = try #require(rendered(session.outcome))
        let links = nodes(withAPI: navigationLinkViewAPI, in: node)
        #expect(links.count == 200)
        #expect(links.allSatisfy { $0.arguments.count == 8 && $0.action(6) == -1 })
        let restingActions = actions(in: node).count
        #expect(restingActions <= links.count + 4)
        node = try await press(links[7].action(1), in: session)
        #expect(depth(of: node) == 1)
        let pushed = nodes(withAPI: navigationLinkViewAPI, in: node).filter { $0.action(6) >= 0 }
        #expect(pushed.count == 1)
        #expect(pushed.first?.int(7) == links[7].int(7))
        node = try await press(pushed.first?.action(6), in: session)
        #expect(depth(of: node) == 0)
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func anItemSiteCountsOnlyChangesThatEqualityCanSee() async throws {
        let session = try #require(session(itemProgram, chrome: .native))
        var node = try #require(rendered(session.outcome))
        node = try await press(buttonAction(titled: "Select one", in: node), in: session)
        let site = { (node: ViewNode) in nodes(withAPI: navigationDestinationSiteViewAPI, in: node).first }
        let shown = try #require(site(node))
        let counter = try #require(shown.int(5))
        #expect(shown.bool(4) == true)
        #expect(shown.int(1) == topScreen(of: node)?.int(2))
        #expect(topScreen(of: node)?.int(4) == counter)
        node = try await press(buttonAction(titled: "Same", in: node), in: session)
        #expect(site(node)?.int(5) == counter)
        node = try await press(buttonAction(titled: "Next", in: node), in: session)
        #expect(site(node)?.int(5) == counter + 1)
        #expect(topScreen(of: node)?.int(4) == counter + 1)
        #expect(nodes(withAPI: navigationScreenViewAPI, in: node).count == 1)
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func aContainedSessionBuildsTheTreeItBuiltBefore() async throws {
        for program in [dismissProgram, swapProgram, nestedLinksProgram, itemProgram] {
            let session = try #require(session(program, chrome: .contained))
            var node = try #require(rendered(session.outcome))
            for title in ["Show", "Show a", "Select one"] {
                if let action = buttonAction(titled: title, in: node) {
                    node = try await press(action, in: session)
                }
            }
            if let first = link(titled: "First", in: node) {
                node = try await press(first.action(1), in: session)
            }
            #expect(nodes(withAPI: navigationDestinationSiteViewAPI, in: node).isEmpty)
            #expect(nodes(withAPI: navigationContainerViewAPI, in: node).allSatisfy { $0.arguments.count == navigationNativeArgument })
            #expect(nodes(withAPI: navigationScreenViewAPI, in: node).allSatisfy { $0.arguments.count == 3 })
            #expect(nodes(withAPI: navigationLinkViewAPI, in: node).allSatisfy { $0.arguments.count == 5 })
            #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
        }
    }

    @Test(arguments: [true, false])
    func aDestinationsSystemCloseKeepsTheClosedScreensDisappearAction(fromTheSystem: Bool) async throws {
        let session = try #require(session(disappearingProgram, chrome: .native))
        var node = try #require(rendered(session.outcome))
        node = try await press(buttonAction(titled: "Show", in: node), in: session)
        let screen = try #require(topScreen(of: node))
        let close = try #require(buttonAction(titled: "Close", in: screen))
        let disappear = try #require(actions(in: screen).first { $0 != close })
        node = try await press(close, in: session)
        #expect(depth(of: node) == 0)
        let siteClose = try #require(nodes(withAPI: navigationDestinationSiteViewAPI, in: node).first).action(3)
        _ = await session.handle([fromTheSystem ? .systemAction(siteClose) : .action(siteClose)])
        _ = session.takeOutput()
        _ = await session.handle([.unattendedAction(disappear)])
        #expect(session.takeOutput() == (fromTheSystem ? "gone\n" : ""))
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func aModelDrawsWithItsSessionsChrome() throws {
        guard case .compiled(let compiled) = compileProgram(source: "import SwiftUI\n\n" + dismissProgram) else {
            Issue.record("the program did not compile")
            return
        }
        for chrome in [ProgramChrome.native, .contained] {
            let session = ProgramSession(compiled, chrome: chrome)
            let node = try #require(rendered(session.outcome))
            let model = ProgramModel(node: node, updates: session.updates)
            #expect(model.chrome == chrome)
            _ = session.close()
        }
    }

    @Test func aNativeSessionDrawnBareDrawsNoEngineStack() throws {
        guard case .compiled(let compiled) = compileProgram(source: "import SwiftUI\n\n" + nestedLinksProgram) else {
            Issue.record("the program did not compile")
            return
        }
        let size = CGSize(width: 240, height: 240)
        let native = ProgramSession(compiled, chrome: .native)
        let contained = ProgramSession(compiled, chrome: .contained)
        let nativeNode = try #require(rendered(native.outcome))
        let containedNode = try #require(rendered(contained.outcome))
        let blank = snapshotPNG(of: Color.white, inFixedSize: size)
        #expect(snapshotPNG(of: InterpretedView(node: containedNode).background(Color.white), inFixedSize: size) != blank)
        #expect(snapshotPNG(of: InterpretedView(node: nativeNode).background(Color.white), inFixedSize: size) == blank)
        _ = native.close()
        _ = contained.close()
    }

    @Test func aNativeSessionHandedToAModelThroughItsHandleStops() throws {
        guard case .compiled(let compiled) = compileProgram(source: "import SwiftUI\n\n" + nestedLinksProgram) else {
            Issue.record("the program did not compile")
            return
        }
        let session = ProgramSession(compiled, chrome: .native)
        let node = try #require(rendered(session.outcome))
        let model = ProgramModel(node: node, handle: { rendered(await session.handle($0)) })
        #expect(model.chrome == .contained)
        _ = snapshotPNG(of: ProgramView(model: model), inFixedSize: CGSize(width: 240, height: 240))
        #expect(model.failure?.reason == .navigationChromeMismatch)
        _ = session.close()
    }

    @Test func aNativeSessionDrawnInsideTheProgramsBoundsStops() async throws {
        guard case .compiled(let compiled) = compileProgram(source: "import SwiftUI\n\n" + dismissProgram) else {
            Issue.record("the program did not compile")
            return
        }
        let live = try #require(LiveProgram(compiled, chrome: .native))
        _ = await live.waitUntilIdle()
        #expect(live.model.failure?.reason == .navigationChromeMismatch)
        _ = await live.finish()
    }
}
}
