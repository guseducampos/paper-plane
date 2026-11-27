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

private let capPath = """
@Observable final class Model { var items: [Int] = []; var flag = false }
func mutate(_ items: inout [Int], _ during: () -> Void) { during(); items.append(1) }
struct ContentView: View {
    @State private var model = Model()
    @State private var a = 0
    @State private var b = 0
    @State private var c = 0
    @State private var d = 0
    @State private var e = 0
    var body: some View {
        VStack {
            Text("items \\(model.items.count) flag \\(model.flag ? 1 : 0) \\(a + b + c + d + e)")
                .onChange(of: model.flag) { old, new in print("flag changed", old, new) }
                .onChange(of: model.items.count) { old, new in print("items changed", old, new) }
            Button("Go") {
                withAnimation(.linear(duration: 0.1)) { a += 1 }
                withAnimation(.linear(duration: 0.2)) { b += 1 }
                withAnimation(.linear(duration: 0.3)) { c += 1 }
                withAnimation(.linear(duration: 0.4)) { d += 1 }
                mutate(&model.items) {
                    withAnimation(.linear(duration: 0.5)) { e += 1 }
                    withAnimation(.easeIn) { model.flag = true }
                }
            }
        }
    }
}
"""

private func duringAccess(_ during: String) -> String {
    """
    @Observable final class Model { var items: [Int] = []; var flag = false }
    func mutate(_ items: inout [Int], _ during: () -> Void) { during(); items.append(1) }
    struct ContentView: View {
        @State private var model = Model()
        @State private var second = Model()
        @State private var other = 0
        var body: some View {
            VStack {
                Text("items \\(model.items.count) flag \\(model.flag ? 1 : 0) second \\(second.flag ? 1 : 0) other \\(other)")
                Button("Go") { mutate(&model.items) { \(during) } }
            }
        }
    }
    """
}

private let manyOpenAccesses = """
@Observable final class Cell { var items: [Int] = []; var flag = false }
func open(_ cells: [Cell], _ index: Int, _ last: () -> Void) {
    guard index < cells.count else { return last() }
    mutate(&cells[index].items) { open(cells, index + 1, last) }
}
func mutate(_ items: inout [Int], _ during: () -> Void) { during(); items.append(1) }
struct ContentView: View {
    @State private var cells = (0..<200).map { _ in Cell() }
    var body: some View {
        VStack {
            Text("first \\(cells[0].items.count) flag \\(cells[0].flag ? 1 : 0)")
            Button("Go") { open(cells, 1, { cells[0].flag = true }) }
        }
    }
}
"""

private let manyOptionalFields = """
final class Payload { let value: Int; init(value: Int) { self.value = value } }
@Observable final class Wide {
    var f0: Payload? = nil; var f1: Payload? = nil; var f2: Payload? = nil; var f3: Payload? = nil; var f4: Payload? = nil
    var f5: Payload? = nil; var f6: Payload? = nil; var f7: Payload? = nil; var f8: Payload? = nil; var f9: Payload? = nil
    var f10: Payload? = nil; var f11: Payload? = nil; var f12: Payload? = nil; var f13: Payload? = nil; var f14: Payload? = nil
    var f15: Payload? = nil; var f16: Payload? = nil; var f17: Payload? = nil; var f18: Payload? = nil; var items: [Int] = []
}
func mutate(_ items: inout [Int], _ during: () -> Void) { during(); items.append(1) }
struct ContentView: View {
    @State private var wide = Wide()
    @State private var other = 0
    var body: some View {
        VStack {
            Text("items \\(wide.items.count) f18 \\(wide.f18?.value ?? -1) f3 \\(wide.f3?.value ?? -1) other \\(other)")
            Button("Go") {
                withAnimation(.linear(duration: 0.2)) { other += 1 }
                mutate(&wide.items) { other += 10 }
                wide.f18 = Payload(value: 7)
            }
        }
    }
}
"""

extension OneAtATimeOnTheMainActor {
@MainActor
@Suite(.serialized)
struct MovedOutFieldTests {
    private func stopsWithAConflict(_ source: String, quantum: Int = .max, _ label: String) async throws {
        let session = try #require(movedOutSession(source, stepQuantum: quantum), "\(label) was rejected")
        let root = try #require(rendered(session.outcome))
        let button = try #require(actions(in: root).last)
        _ = await session.handle([.action(button)])
        #expect(session.failure?.reason == .observableChangedDuringAnotherChange, "\(label): \(String(describing: session.failure))")
        #expect(session.takeOutput() == "", "\(label)")
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0), "\(label)")
    }

    @Test(arguments: [Int.max, 1, 3])
    func anObservableFieldChangedDuringAnotherObservableChangeStops(quantum: Int) async throws {
        for field in movedOutFields {
            let source = fieldProgram(declaration: field.declaration, initial: field.initial, mutation: field.mutation, shown: field.shown) + fieldTypes
            try await stopsWithAConflict(source, quantum: quantum, field.declaration)
            for wrapped in [false, true] {
                try await stopsWithAConflict(plainProgram(field.declaration, field.initial, field.mutation, field.shown, wrapped: wrapped) + fieldTypes, quantum: quantum, "\(field.declaration) within one group, wrapped \(wrapped)")
            }
        }
    }

    @Test func theCapPathTheJoiningPathAndAnotherObjectStop() async throws {
        try await stopsWithAConflict(capPath, "cap path")
        try await stopsWithAConflict(duringAccess("withAnimation(.linear(duration: 0.2)) { other += 1; model.flag = true }"), "joining path")
        try await stopsWithAConflict(duringAccess("withAnimation(.linear(duration: 0.2)) { second.flag = true }"), "another object")
        try await stopsWithAConflict(duringAccess("second.flag.toggle()"), "another object without animation")
        try await stopsWithAConflict(manyOpenAccesses, "200 open accesses")
    }

    @Test func aStateChangeDuringAnObservableChangeRunsAndDrawsEveryGroup() async throws {
        let session = try #require(movedOutSession(duringAccess("withAnimation(.linear(duration: 0.2)) { other += 1 }")))
        let ids = actions(in: try #require(rendered(session.outcome)))
        let outcome = await session.handle([.action(ids[0])])
        #expect(session.failure == nil, "\(String(describing: session.failure))")
        #expect(rendered(outcome).flatMap(firstText) == "items 1 flag 0 second 0 other 1")
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func aWideObjectWithNilOptionalsDrawsEveryGroupWithItsOwnValues() async throws {
        let session = try #require(movedOutSession(manyOptionalFields))
        let ids = actions(in: try #require(rendered(session.outcome)))
        let outcome = await session.handle([.action(ids[0])])
        #expect(session.failure == nil, "\(String(describing: session.failure))")
        #expect(session.takeIntermediateSteps().map { firstText(in: $0.node) } == ["items 0 f18 -1 f3 -1 other 1"])
        #expect(rendered(outcome).flatMap(firstText) == "items 1 f18 7 f3 -1 other 11")
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func aTrapDuringTheAccessStopsWithoutCrashing() async throws {
        for field in movedOutFields {
            let source = fieldProgram(declaration: field.declaration, initial: field.initial, mutation: field.mutation, shown: field.shown, trapsInside: true) + fieldTypes
            let session = try #require(movedOutSession(source), "\(field.declaration) was rejected")
            let ids = actions(in: try #require(rendered(session.outcome)))
            _ = await session.handle([.action(ids[0])])
            #expect(session.failure?.reason == .indexOutOfRange, "\(field.declaration): \(String(describing: session.failure))")
            #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0), "\(field.declaration)")
        }
    }
}
}
