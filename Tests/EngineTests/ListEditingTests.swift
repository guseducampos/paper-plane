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

private func rowKeys(_ rows: ViewNode) -> [LazyRowKey] {
    guard rows.api == lazyRowsViewAPI else {
        return rows.views(0).map { row in row.string(0).map { .text($0) } ?? .number(row.int(0) ?? Int.min) }
    }
    if let texts = rows.texts(4) { return texts.map { .text($0) } }
    if let numbers = rows.integers(4) { return numbers.map { .number($0) } }
    let lower = rows.int(0) ?? 0
    return (0..<(rows.int(1) ?? 0)).map { .number(lower + $0) }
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
    let keys: [LazyRowKey]
    let delete: Int?
    let move: Int?

    init?(_ node: ViewNode) {
        guard node.api == editableRowsAPI else { return nil }
        keys = rowKeys(node.view(0))
        delete = node.arguments[2] == nil ? nil : node.action(2)
        move = node.arguments[3] == nil ? nil : node.action(3)
    }

    func deleting(_ offsets: [Int]) -> [ProgramEvent] {
        guard let delete else { return [] }
        return [.listEdit(ListEdit(commit: delete, rows: offsets.map(row(at:))))]
    }

    func moving(_ offsets: [Int], to destination: Int) -> [ProgramEvent] {
        guard let move else { return [] }
        let target: ListEditDestination = destination == keys.count ? .end : .row(row(at: destination))
        return [.listEdit(ListEdit(commit: move, rows: offsets.map(row(at:)), destination: target))]
    }

    private func row(at offset: Int) -> ListEditRow {
        ListEditRow(key: keys[offset], offset: offset)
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

private let lazyEditedList = """
struct Item: Identifiable {
    let id: Int
}

struct ContentView: View {
    @State private var items = (0..<5000).map { Item(id: $0) }

    var body: some View {
        List {
            ForEach(items) { item in
                Text("Row \\(item.id)")
            }
            .onDelete { offsets in
                items.remove(atOffsets: offsets)
                print("delete \\(Array(offsets))", items.count, items[0].id, items[1].id)
            }
            .onMove { source, destination in
                items.move(fromOffsets: source, toOffset: destination)
                print("move \\(Array(source)) to \\(destination)", items.count, items[0].id, items[1].id)
            }
        }
    }
}
"""

private let lazyEditedForm = lazyEditedList.replacingOccurrences(of: "        List {\n            ForEach", with: "        Form {\n            ForEach")

extension OneAtATimeOnTheMainActor {
@MainActor
@Suite(.serialized)
struct ListEditingSessionTests {
    @Test func deletingRowsRunsTheActionOnceWithEveryOffset() async throws {
        let session = try #require(editingSession(fruitList))
        var node = try #require(rendered(session.outcome))
        var actions = try #require(editableRows(in: node).first.flatMap(EditingActions.init))
        #expect(actions.keys.count == 4)
        node = try #require(rendered(await session.handle(actions.deleting([0, 2]))))
        #expect(session.takeOutput() == "delete [0, 2]\n[\"Pear\", \"Fig\"]\n")
        actions = try #require(editableRows(in: node).first.flatMap(EditingActions.init))
        #expect(actions.keys.count == 2)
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
        #expect(actions.keys.count == 3)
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

    @Test func aLazyListOfFiveThousandRowsDeletesAndMovesByTheOffsetsOfItsRowsNow() async throws {
        guard case .compiled(let compiled) = compileProgram(source: "import SwiftUI\n\n" + lazyEditedList) else {
            Issue.record("rejected")
            return
        }
        let session = ProgramSession(compiled, lazyRows: .onDemand)
        var node = try #require(rendered(session.outcome))
        var actions = try #require(editableRows(in: node).first.flatMap(EditingActions.init))
        #expect(editableRows(in: node).first?.view(0).api == lazyRowsViewAPI)
        #expect(actions.keys.count == 5000)
        node = try #require(rendered(await session.handle(actions.deleting([4000, 2]))))
        #expect(session.takeOutput() == "delete [2, 4000] 4998 0 1\n")
        actions = try #require(editableRows(in: node).first.flatMap(EditingActions.init))
        #expect(actions.keys.count == 4998)
        node = try #require(rendered(await session.handle(actions.moving([0], to: 4998))))
        #expect(session.takeOutput() == "move [0] to 4998 4998 1 3\n")
        actions = try #require(editableRows(in: node).first.flatMap(EditingActions.init))
        _ = await session.handle(actions.moving([4997], to: 0))
        #expect(session.takeOutput() == "move [4997] to 0 4998 0 1\n")
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func anEditedFormOfFiveThousandRowsOnIOSIsLazyAndDeletesAndMovesByKey() async throws {
        #expect(lazyEditedForm != lazyEditedList)
        guard case .compiled(let compiled) = compileProgram(source: "import SwiftUI\n\n" + lazyEditedForm, platform: .iOS) else {
            Issue.record("rejected")
            return
        }
        let session = ProgramSession(compiled, lazyRows: .onDemand)
        let node = try #require(rendered(session.outcome))
        let old = try #require(editableRows(in: node).first.flatMap(EditingActions.init))
        #expect(editableRows(in: node).first?.view(0).api == lazyRowsViewAPI)
        #expect(old.keys.count == 5000)
        _ = await session.handle(old.deleting([0]))
        #expect(session.takeOutput() == "delete [0] 4999 1 2\n")
        _ = await session.handle(old.moving([4], to: 1))
        #expect(session.takeOutput() == "move [3] to 0 4999 4 1\n")
        _ = await session.handle(old.deleting([0]))
        #expect(session.takeOutput() == "")
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func aStaleEditOfALazyListFollowsItsRowsByKey() async throws {
        guard case .compiled(let compiled) = compileProgram(source: "import SwiftUI\n\n" + lazyEditedList) else {
            Issue.record("rejected")
            return
        }
        let session = ProgramSession(compiled, lazyRows: .onDemand)
        let node = try #require(rendered(session.outcome))
        let old = try #require(editableRows(in: node).first.flatMap(EditingActions.init))
        _ = await session.handle(old.deleting([0]))
        #expect(session.takeOutput() == "delete [0] 4999 1 2\n")
        _ = await session.handle(old.deleting([0]))
        #expect(session.takeOutput() == "")
        _ = await session.handle(old.deleting([3]))
        #expect(session.takeOutput() == "delete [2] 4998 1 2\n")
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

    @Test(arguments: [
        ("[\"A\", \"A\", \"B\"]", "ForEach(names, id: \\.self) { Text($0) }", [1], nil as Int?, "[1]\n[\"A\", \"B\"]\n"),
        ("[\"A\", \"A\", \"B\"]", "ForEach(names, id: \\.self) { Text($0) }", [1, 2], nil, "[1, 2]\n[\"A\"]\n"),
        ("[\"A\", \"B\", \"A\"]", "ForEach(names, id: \\.self) { Text($0) }", [2], 0, "[2] 0\n[\"A\", \"A\", \"B\"]\n"),
        ("[\"A\", \"B\", \"A\", \"C\"]", "ForEach(names, id: \\.self) { Text($0) }", [1], 2, "[1] 2\n[\"A\", \"B\", \"A\", \"C\"]\n"),
        ("[\"A\", \"B\", \"A\"]", "ForEach(names.map { Tagged($0) }) { Text($0.id) }", [2], nil, "[2]\n[\"A\", \"B\"]\n"),
    ] as [(String, String, [Int], Int?, String)])
    func editsOfRowsSharingAnIdPassTheirExactOffsets(names: String, rows: String, offsets: [Int], destination: Int?, expected: String) async throws {
        let session = try #require(editingSession("""
        struct Tagged: Identifiable {
            let id: String
            init(_ id: String) { self.id = id }
        }

        struct ContentView: View {
            @State private var names = \(names)

            var body: some View {
                List {
                    \(rows)
                    .onDelete { offsets in
                        print(Array(offsets))
                        names.remove(atOffsets: offsets)
                        print(names)
                    }
                    .onMove { source, destination in
                        print(Array(source), destination)
                        names.move(fromOffsets: source, toOffset: destination)
                        print(names)
                    }
                }
            }
        }
        """))
        let node = try #require(rendered(session.outcome))
        let actions = try #require(editableRows(in: node).first.flatMap(EditingActions.init))
        if let destination {
            _ = await session.handle(actions.moving(offsets, to: destination))
        } else {
            _ = await session.handle(actions.deleting(offsets))
        }
        #expect(session.takeOutput() == expected)
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func aStaleEditOfRowsSharingAnIdNamesTheFirstUnnamedRowWithItsKey() async throws {
        let session = try #require(editingSession("""
        struct ContentView: View {
            @State private var names = ["A", "A", "B"]

            var body: some View {
                VStack {
                    Button("Add") { names.insert("C", at: 0) }
                    List {
                        ForEach(names, id: \\.self) { Text($0) }
                            .onDelete { offsets in
                                print(Array(offsets))
                                names.remove(atOffsets: offsets)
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
        _ = await session.handle(old.deleting([0, 1]))
        #expect(session.takeOutput() == "[1, 2]\n")
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }
    @Test(arguments: [
        ("", ".onDelete(perform: deleter())", "data\nperform\n"),
        ("", ".onMove(perform: mover())", "data\nmove\n"),
        ("", ".onMove(perform: mover())\n.onDelete(perform: deleter())", "data\nmove\nperform\n"),
        (".listRowBackground(Color.clear)", ".onDelete(perform: deleter())\n.onMove(perform: mover())", "data\nperform\nmove\n"),
    ] as [(String, String, String)])
    func editedRowsReadTheirDataBeforeTheEditingActions(row: String, modifiers: String, expected: String) async throws {
        let source = """
        func names() -> [String] {
            print("data")
            return ["a", "b"]
        }

        func deleter() -> (IndexSet) -> Void {
            print("perform")
            return { _ in }
        }

        func mover() -> (IndexSet, Int) -> Void {
            print("move")
            return { _, _ in }
        }

        struct ContentView: View {
            var body: some View {
                List {
                    ForEach(names(), id: \\.self) { name in
                        Text(name)\(row)
                    }
                    \(modifiers)
                }
            }
        }
        """
        guard case .compiled(let compiled) = compileProgram(source: "import SwiftUI\n\n" + source) else {
            Issue.record("rejected")
            return
        }
        let session = ProgramSession(compiled, lazyRows: .onDemand)
        #expect(rendered(session.outcome) != nil)
        #expect(session.takeOutput() == expected)
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }
}
}
