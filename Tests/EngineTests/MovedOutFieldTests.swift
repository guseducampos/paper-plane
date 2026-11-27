import Engine
import EngineBytecode
import EngineVM
import Testing

private func movedOutSession(_ source: String, stepQuantum: Int = .max) -> ProgramSession? {
    guard case .compiled(let compiled) = compileProgram(source: "import SwiftUI\n\n" + source) else { return nil }
    return ProgramSession(compiled, stepQuantum: stepQuantum)
}

private func rendered(_ outcome: ViewOutcome) -> ViewNode? {
    if case .rendered(let node) = outcome { return node }
    return nil
}

private func firstText(in root: ViewNode) -> String? {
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
    return found.first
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

private func fieldProgram(declaration: String, initial: String, mutation: String, shown: String, trapsInside: Bool = false) -> String {
    """
    @Observable
    final class Model {
        var field: \(declaration) = \(initial)
        var flag = false
    }

    func mutate(_ field: inout \(declaration), _ during: () -> Void) {
        during()
        \(mutation)
    }

    struct ContentView: View {
        @State private var model = Model()

        var body: some View {
            VStack {
                Text("field \\(\(shown)) flag \\(model.flag ? 1 : 0)")
                Button("Go") { mutate(&model.field, animateFlag) }
            }
        }

        func animateFlag() {
            \(trapsInside ? "let values = [1]; _ = values[values.count]" : "")
            withAnimation(.linear(duration: 0.2)) { model.flag = true }
        }
    }
    """
}

private let movedOutFields: [(declaration: String, initial: String, mutation: String, shown: String, expected: String)] = [
    ("[Int]", "[]", "field.append(1)", "model.field.count", "field 1 flag 1"),
    ("String", #""""#, #"field += "a""#, "model.field.count", "field 1 flag 1"),
    ("Holder", "Holder()", "field.items.append(1)", "model.field.items.count", "field 1 flag 1"),
    ("Box", "Box()", "field = Box(value: 1)", "model.field.value", "field 1 flag 1"),
]

private let fieldTypes = """

struct Holder {
    var items: [Int] = []
}

final class Box {
    let value: Int
    init(value: Int = 0) { self.value = value }
}
"""

private func plainProgram(_ declaration: String, _ initial: String, _ mutation: String, _ shown: String, wrapped: Bool) -> String {
    """
    @Observable
    final class Model {
        var field: \(declaration) = \(initial)
        var flag = false
    }

    func mutate(_ field: inout \(declaration), _ during: () -> Void) {
        during()
        \(mutation)
    }

    struct ContentView: View {
        @State private var model = Model()
        @State private var other = 0

        var body: some View {
            VStack {
                Text("field \\(\(shown)) flag \\(model.flag ? 1 : 0) other \\(other)")
                Button("Go") {
                    withAnimation(.linear(duration: 0.2)) { other += 1 }
                    \(wrapped ? "withAnimation(.easeIn(duration: 0.2)) { mutate(&model.field) { model.flag = true } }" : "mutate(&model.field) { model.flag = true }")
                }
            }
        }
    }
    """
}

extension OneAtATimeOnTheMainActor {
@MainActor
@Suite(.serialized)
struct MovedOutFieldTests {
    @Test(arguments: [Int.max, 1, 3])
    func anObservableFieldChangedAroundANewGroupStopsWithoutCrashing(quantum: Int) async throws {
        for field in movedOutFields {
            let source = fieldProgram(declaration: field.declaration, initial: field.initial, mutation: field.mutation, shown: field.shown) + fieldTypes
            let session = try #require(movedOutSession(source, stepQuantum: quantum), "\(field.declaration) was rejected")
            let ids = actions(in: try #require(rendered(session.outcome)))
            _ = await session.handle([.action(ids[0])])
            #expect(session.failure?.reason == .observableChangedDuringAnimation, "\(field.declaration): \(String(describing: session.failure))")
            #expect(session.takeOutput() == "")
            _ = session.close()
        }
    }

    @Test(arguments: [Int.max, 1, 3])
    func anObservableFieldChangedWithinOneGroupDrawsEveryGroup(quantum: Int) async throws {
        for field in movedOutFields {
            for wrapped in [false, true] {
                let source = plainProgram(field.declaration, field.initial, field.mutation, field.shown, wrapped: wrapped) + fieldTypes
                let session = try #require(movedOutSession(source, stepQuantum: quantum), "\(field.declaration) was rejected")
                let ids = actions(in: try #require(rendered(session.outcome)))
                let outcome = await session.handle([.action(ids[0])])
                #expect(session.failure == nil, "\(field.declaration): \(String(describing: session.failure))")
                #expect(rendered(outcome).flatMap(firstText) == field.expected + " other 1", "\(field.declaration) wrapped \(wrapped)")
                let steps = session.takeIntermediateSteps()
                #expect(steps.map { firstText(in: $0.node) } == ["field 0 flag 0 other 1"], "\(field.declaration) wrapped \(wrapped)")
                #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0), "\(field.declaration)")
            }
        }
    }

    @Test func aTrapDuringTheAccessStopsWithoutCrashing() async throws {
        for field in movedOutFields {
            let source = fieldProgram(declaration: field.declaration, initial: field.initial, mutation: field.mutation, shown: field.shown, trapsInside: true) + fieldTypes
            let session = try #require(movedOutSession(source), "\(field.declaration) was rejected")
            let ids = actions(in: try #require(rendered(session.outcome)))
            _ = await session.handle([.action(ids[0])])
            #expect(session.failure?.reason == .indexOutOfRange, "\(field.declaration): \(String(describing: session.failure))")
            _ = session.close()
        }
    }
}
}
