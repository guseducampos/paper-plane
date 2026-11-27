import Engine
import EngineBytecode
import EngineVM
import Testing

private func presenting(_ modifier: String, state: String = "@State private var shown = false", body: String) -> String {
    """
    import SwiftUI

    struct ContentView: View {
        \(state)
        @State private var count = 0

        var body: some View {
            NavigationStack {
                VStack {
                    Text("count \\(count)")
                    Button("Go") { \(body) }
                }
                \(modifier)
            }
        }
    }
    """
}

private let flagModifiers = [
    ".sheet(isPresented: $shown) { Text(\"Sheet\").onAppear { print(\"appeared\") } }",
    ".popover(isPresented: $shown) { Text(\"Popover\").onAppear { print(\"appeared\") } }",
    ".alert(\"Alert\", isPresented: $shown) { Button(\"OK\") {} }",
    ".confirmationDialog(\"Dialog\", isPresented: $shown) { Button(\"OK\") {} }",
    ".navigationDestination(isPresented: $shown) { Text(\"Pushed\").onAppear { print(\"appeared\") } }",
]

private let itemModifier = ".navigationDestination(item: $shown) { value in Text(\"Pushed \\(value)\").onAppear { print(\"appeared\") } }"

@MainActor
private func outcome(of source: String, presses: Int = 1) async throws -> (ProgramSession, String) {
    guard case .compiled(let compiled) = compileProgram(source: source) else {
        Issue.record("rejected: \(source)")
        throw CancellationError()
    }
    let session = ProgramSession(compiled)
    for _ in 0..<presses {
        guard case .rendered(let root) = session.outcome else { break }
        var ids: [Int] = []
        func visit(_ node: ViewNode) {
            for argument in node.argumentsShownToTheUser {
                switch argument {
                case .action(let id)?: ids.append(id)
                case .view(let child)?: visit(child)
                case .views(let children)?: children.forEach(visit)
                default: continue
                }
            }
        }
        visit(root)
        guard let go = ids.first else { break }
        _ = await session.handle([.action(go)])
    }
    return (session, session.takeOutput())
}

extension OneAtATimeOnTheMainActor {
@MainActor
@Suite(.serialized)
struct PresentationChangeTests {
    @Test(arguments: flagModifiers)
    func openingAndClosingInOneActionUnderTwoTransactionsStops(modifier: String) async throws {
        let (session, output) = try await outcome(of: presenting(modifier, body: "withAnimation(.linear(duration: 0.2)) { shown = true }; count += 1; shown = false"))
        #expect(session.failure?.reason == .presentationChangedWithinAnAction, "\(modifier): \(String(describing: session.failure))")
        #expect(output == "")
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func aFullScreenCoverOpenedAndClosedInOneActionStopsOnIOS() async throws {
        let source = presenting(".fullScreenCover(isPresented: $shown) { Text(\"Cover\").onAppear { print(\"appeared\") } }", body: "withAnimation(.linear(duration: 0.2)) { shown = true }; count += 1; shown = false")
        guard case .compiled(let compiled) = compileProgram(source: source, platform: .iOS) else {
            Issue.record("rejected")
            return
        }
        let session = ProgramSession(compiled)
        guard case .rendered(let root) = session.outcome else { return }
        var ids: [Int] = []
        func visit(_ node: ViewNode) {
            for argument in node.argumentsShownToTheUser {
                switch argument {
                case .action(let id)?: ids.append(id)
                case .view(let child)?: visit(child)
                case .views(let children)?: children.forEach(visit)
                default: continue
                }
            }
        }
        visit(root)
        _ = await session.handle([.action(try #require(ids.first))])
        #expect(session.failure?.reason == .presentationChangedWithinAnAction, "\(String(describing: session.failure))")
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func pushingAnItemAndClearingItInOneActionStops() async throws {
        let (session, output) = try await outcome(of: presenting(itemModifier, state: "@State private var shown: Int?", body: "withAnimation(.linear(duration: 0.2)) { shown = 3 }; count += 1; shown = nil"))
        #expect(session.failure?.reason == .presentationChangedWithinAnAction, "\(String(describing: session.failure))")
        #expect(output == "")
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test(arguments: flagModifiers)
    func closingAndReopeningInOneActionStops(modifier: String) async throws {
        let (session, _) = try await outcome(of: presenting(modifier, body: "if shown { withAnimation(.linear(duration: 0.2)) { shown = false }; count += 1; shown = true } else { shown = true }"), presses: 2)
        #expect(session.failure?.reason == .presentationChangedWithinAnAction, "\(modifier): \(String(describing: session.failure))")
        _ = session.close()
    }

    @Test(arguments: flagModifiers)
    func openingInAnyGroupThatTheFinalTreeKeepsRuns(modifier: String) async throws {
        for body in [
            "count += 1; withAnimation(.linear(duration: 0.2)) { shown = true }",
            "withAnimation(.linear(duration: 0.2)) { shown = true }; count += 1",
        ] {
            let (session, _) = try await outcome(of: presenting(modifier, body: body))
            #expect(session.failure == nil, "\(modifier) \(body): \(String(describing: session.failure))")
            #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
        }
    }
}
}
