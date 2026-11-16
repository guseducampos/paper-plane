import Engine
import EngineBytecode
import EngineVM
import Testing

private let presentationLayerAPI = -32
private let computedBindingAPI = -38

private func computedSession(_ body: String) -> ProgramSession? {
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

private func boundValue(in node: ViewNode, at index: Int) -> (id: Int, value: ViewArgument)? {
    switch node.argumentValue(index) {
    case .boolBinding(let id, let value)?: (id, .bool(value))
    case .stringBinding(let id, let value)?: (id, .string(value))
    case .intBinding(let id, let value)?: (id, .int(value))
    case .doubleBinding(let id, let value)?: (id, .double(value))
    default: nil
    }
}

extension OneAtATimeOnTheMainActor {
@MainActor
@Suite(.serialized)
struct ComputedBindingSessionTests {
    @Test func anAlertBoundWithGetAndSetShowsFromTheGetterAndClosesThroughTheSetter() async throws {
        let session = try #require(computedSession("""
        struct ContentView: View {
            @State private var itemToDelete: String?

            var body: some View {
                VStack {
                    Button("Ask") { itemToDelete = "milk" }
                }
                .alert("Delete?", isPresented: Binding(
                    get: { itemToDelete != nil },
                    set: { isShown in
                        print("set \\(isShown)")
                        if !isShown { itemToDelete = nil }
                    }
                )) {
                    Button("Delete", role: .destructive) { print("delete \\(itemToDelete ?? "none")") }
                }
            }
        }
        """))
        var node = try #require(rendered(session.outcome))
        #expect(nodes(withAPI: presentationLayerAPI, in: node).isEmpty)
        let ask = try #require(actions(in: node).first)
        node = try #require(rendered(await session.handle([.action(ask)])))
        let layer = try #require(nodes(withAPI: presentationLayerAPI, in: node).first)
        let delete = try #require(actions(in: layer).first { $0 != layer.action(3) })
        node = try #require(rendered(await session.handle([.action(delete), .action(layer.action(3))])))
        #expect(nodes(withAPI: presentationLayerAPI, in: node).isEmpty)
        #expect(session.takeOutput() == "delete milk\nset false\n")
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func aControlWriteRunsTheSetterAndTheControlShowsTheGetter() async throws {
        let session = try #require(computedSession("""
        struct ContentView: View {
            @State private var level = 2

            var body: some View {
                Stepper("Level", value: Binding(get: { level * 10 }, set: { newValue in
                    level = newValue / 10
                    print("set \\(newValue)")
                }))
            }
        }
        """))
        var node = try #require(rendered(session.outcome))
        var wrapper = try #require(nodes(withAPI: computedBindingAPI, in: node).first)
        let index = try #require(wrapper.int(2))
        let bound = try #require(boundValue(in: wrapper.view(0), at: index))
        #expect(bound.value == .int(20))
        node = try #require(rendered(await session.handle([.write(bound.id, .int(57)), .action(wrapper.action(1))])))
        #expect(session.takeOutput() == "set 57\n")
        wrapper = try #require(nodes(withAPI: computedBindingAPI, in: node).first)
        #expect(boundValue(in: wrapper.view(0), at: index)?.value == .int(50))
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }
}
}
