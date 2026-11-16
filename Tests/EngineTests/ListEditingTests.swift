import Engine
import EngineBytecode
import EngineVM
import Testing

private let editableRowsAPI = -36

private func editingSession(_ body: String) -> ProgramSession? {
    guard case .compiled(let compiled) = compileProgram(source: "import SwiftUI\n\n" + body) else { return nil }
    return ProgramSession(compiled)
}

private func rendered(_ outcome: ViewOutcome) -> ViewNode? {
    if case .rendered(let node) = outcome { return node }
    return nil
}

private func editableRows(in root: ViewNode) -> [ViewNode] {
    var found: [ViewNode] = []
    func visit(_ node: ViewNode) {
        if node.api == editableRowsAPI { found.append(node) }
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

private func markActions(_ marks: [ViewNode]) -> [Int] {
    marks.flatMap { mark -> [Int] in
        if case .action(let id)? = mark.arguments.first { return [id] }
        return mark.views(0).flatMap { row in markActions(row.views(1)) }
    }
}

private func firstAction(in node: ViewNode) -> Int? {
    for argument in node.arguments {
        switch argument {
        case .action(let id)?: return id
        case .view(let child)?: if let found = firstAction(in: child) { return found }
        case .views(let children)?: if let found = children.lazy.compactMap(firstAction).first { return found }
        default: continue
        }
    }
    return nil
}

private struct EditingActions {
    let marks: [Int]
    let delete: Int?
    let move: Int?

    init?(_ node: ViewNode) {
        guard node.api == editableRowsAPI else { return nil }
        marks = markActions(node.views(1))
        delete = node.arguments[2] == nil ? nil : node.action(2)
        move = node.arguments[3] == nil ? nil : node.action(3)
    }

    func deleting(_ offsets: [Int]) -> [ProgramEvent] {
        [.actionGroup(offsets.map { marks[$0] } + (delete.map { [$0] } ?? []))]
    }

    func moving(_ offsets: [Int], to destination: Int) -> [ProgramEvent] {
        [.actionGroup((offsets + [destination]).map { marks[$0] } + (move.map { [$0] } ?? []))]
    }
}

private let fruitList = """
struct ContentView: View {
    @State private var fruits = ["Apple", "Pear", "Plum", "Fig"]

    var body: some View {
        List {
            ForEach(fruits, id: \\.self) { fruit in
                Text(fruit)
            }
            .onDelete { offsets in
                print("delete \\(Array(offsets))")
                fruits.remove(atOffsets: offsets)
                print(fruits)
            }
            .onMove { source, destination in
                print("move \\(Array(source)) to \\(destination)")
                fruits.move(fromOffsets: source, toOffset: destination)
                print(fruits)
            }
        }
    }
}
"""

extension OneAtATimeOnTheMainActor {
@MainActor
@Suite(.serialized)
struct ListEditingSessionTests {
    @Test func deletingRowsRunsTheActionOnceWithEveryOffset() async throws {
        let session = try #require(editingSession(fruitList))
        var node = try #require(rendered(session.outcome))
        var actions = try #require(editableRows(in: node).first.flatMap(EditingActions.init))
        #expect(actions.marks.count == 5)
        node = try #require(rendered(await session.handle(actions.deleting([0, 2]))))
        #expect(session.takeOutput() == "delete [0, 2]\n[\"Pear\", \"Fig\"]\n")
        actions = try #require(editableRows(in: node).first.flatMap(EditingActions.init))
        #expect(actions.marks.count == 3)
        node = try #require(rendered(await session.handle(actions.deleting([1]))))
        #expect(session.takeOutput() == "delete [1]\n[\"Pear\"]\n")
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func movingRowsPassesTheOffsetsAndTheDestination() async throws {
        let session = try #require(editingSession(fruitList))
        var node = try #require(rendered(session.outcome))
        var actions = try #require(editableRows(in: node).first.flatMap(EditingActions.init))
        node = try #require(rendered(await session.handle(actions.moving([0, 1], to: 4))))
        #expect(session.takeOutput() == "move [0, 1] to 4\n[\"Plum\", \"Fig\", \"Apple\", \"Pear\"]\n")
        actions = try #require(editableRows(in: node).first.flatMap(EditingActions.init))
        _ = await session.handle(actions.moving([3], to: 0))
        #expect(session.takeOutput() == "move [3] to 0\n[\"Pear\", \"Plum\", \"Fig\", \"Apple\"]\n")
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func aMethodPassedToOnDeleteRemovesTheRowFromARange() async throws {
        let session = try #require(editingSession("""
        struct ContentView: View {
            @State private var count = 3
            @State private var removed: [Int] = []

            var body: some View {
                List {
                    ForEach(0..<count, id: \\.self) { row in
                        Text("Row \\(row)")
                    }
                    .onDelete(perform: delete)
                }
            }

            func delete(at offsets: IndexSet) {
                for offset in offsets {
                    removed.append(offset)
                }
                count -= offsets.count
                print(removed, count, offsets.first ?? -1, offsets.contains(2))
            }
        }
        """))
        let node = try #require(rendered(session.outcome))
        let actions = try #require(editableRows(in: node).first.flatMap(EditingActions.init))
        #expect(actions.marks.count == 4)
        #expect(actions.move == nil)
        _ = await session.handle(actions.deleting([2]))
        #expect(session.takeOutput() == "[2] 2 2 true\n")
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func swipeAndContextMenuButtonsRunTheirActions() async throws {
        let session = try #require(editingSession("""
        struct ContentView: View {
            @State private var names = ["Ada", "Grace"]

            var body: some View {
                List {
                    ForEach(names, id: \\.self) { name in
                        Text(name)
                            .swipeActions {
                                Button(role: .destructive) {
                                    print("swipe \\(name)")
                                    names.removeAll { $0 == name }
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                            .contextMenu {
                                Button("Shout") { print("menu \\(name.uppercased())") }
                            }
                    }
                }
            }
        }
        """))
        let node = try #require(rendered(session.outcome))
        var actions: [Int] = []
        func visit(_ node: ViewNode) {
            for argument in node.arguments {
                switch argument {
                case .action(let id)?: actions.append(id)
                case .view(let child)?: visit(child)
                case .views(let children)?: children.forEach(visit)
                default: continue
                }
            }
        }
        visit(node)
        #expect(actions.count == 4)
        _ = await session.handle([.action(actions[1])])
        #expect(session.takeOutput() == "menu ADA\n")
        _ = await session.handle([.action(actions[0])])
        #expect(session.takeOutput() == "swipe Ada\n")
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func staleEditsNamingARemovedRowDoNothing() async throws {
        let session = try #require(editingSession(fruitList))
        let node = try #require(rendered(session.outcome))
        let old = try #require(editableRows(in: node).first.flatMap(EditingActions.init))
        _ = await session.handle(old.deleting([0, 1, 2]))
        #expect(session.takeOutput() == "delete [0, 1, 2]\n[\"Fig\"]\n")
        let afterMove = await session.handle(old.moving([0], to: 4))
        #expect(rendered(afterMove) != nil)
        #expect(session.takeOutput() == "")
        _ = await session.handle(old.deleting([2, 3]))
        #expect(session.takeOutput() == "")
        _ = await session.handle(old.moving([3], to: 4))
        #expect(session.takeOutput() == "move [0] to 1\n[\"Fig\"]\n")
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func aStaleDeleteAfterARowIsInsertedNamesTheSameRow() async throws {
        let session = try #require(editingSession("""
        struct ContentView: View {
            @State private var fruits = ["Apple", "Pear"]

            var body: some View {
                VStack {
                    Button("Add") { fruits.insert("Kiwi", at: 0) }
                    List {
                        ForEach(fruits, id: \\.self) { fruit in
                            Text(fruit)
                        }
                        .onDelete { offsets in
                            fruits.remove(atOffsets: offsets)
                            print(fruits)
                        }
                    }
                }
            }
        }
        """))
        let node = try #require(rendered(session.outcome))
        let old = try #require(editableRows(in: node).first.flatMap(EditingActions.init))
        let add = try #require(firstAction(in: node))
        _ = await session.handle([.action(add)])
        _ = await session.handle(old.deleting([0]))
        #expect(session.takeOutput() == "[\"Kiwi\", \"Pear\"]\n")
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }
}
}
