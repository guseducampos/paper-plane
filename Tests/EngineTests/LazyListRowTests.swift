@testable import Engine
import EngineBytecode
import EngineIR
import EngineParse
import EngineResolve
import EngineVM
import Testing

private func lazySites(in node: ViewNode) -> [ViewNode] {
    var found: [ViewNode] = []
    func visit(_ node: ViewNode) {
        if node.api == lazyRowsViewAPI { found.append(node) }
        for argument in node.arguments {
            switch argument {
            case .view(let child)?: visit(child)
            case .views(let children)?: children.forEach(visit)
            default: break
            }
        }
    }
    visit(node)
    return found
}

private func eagerRows(in node: ViewNode) -> Int {
    var count = 0
    func visit(_ node: ViewNode) {
        if node.api == forEachViewAPI { count += node.views(0).count }
        for argument in node.arguments {
            switch argument {
            case .view(let child)?: visit(child)
            case .views(let children)?: children.forEach(visit)
            default: break
            }
        }
    }
    visit(node)
    return count
}

private func listProgram(_ list: String, extra: String = "") -> String {
    """
    import SwiftUI

    \(extra)

    struct Item: Identifiable, Hashable {
        let id: Int
    }

    struct ContentView: View {
        @State private var counter = 0
        @State private var picked: Int?
        @State private var query = ""
        @State private var items = (0..<40).map { Item(id: $0) }
        private let names = (0..<40).map { "Name \\($0)" }

        var body: some View {
            VStack {
                Button("Counter \\(counter)") { counter += 1 }
                \(list)
            }
        }
    }
    """
}

@MainActor
private func render(_ source: String, platform: TargetPlatform = .macOS) -> ViewNode? {
    guard case .compiled(let program) = compileProgram(source: source, platform: platform) else {
        Issue.record("rejected: \(runProgram(source: source).outcome)")
        return nil
    }
    let session = ProgramSession(program, lazyRows: .onDemand)
    defer { _ = session.close() }
    guard case .rendered(let node) = session.outcome else {
        Issue.record("did not render: \(session.outcome)")
        return nil
    }
    return node
}

struct ListRowCase: Sendable, CustomTestStringConvertible {
    let name: String
    let list: String
    var platform: TargetPlatform = .macOS
    var rows = 40

    var testDescription: String { name }
}

@Suite struct LazyListRowFormTests {
    static let lazyLists = [
        ListRowCase(name: "List { ForEach }", list: "List { ForEach(0..<40, id: \\.self) { number in Text(\"Row \\(number)\") } }"),
        ListRowCase(name: "List { Section { ForEach } }", list: "List { Section { ForEach(items) { item in Text(\"Row \\(item.id)\") } } header: { Text(\"H\") } footer: { Text(\"F\") } }"),
        ListRowCase(name: "static rows around a ForEach", list: "List { Text(\"Before\"); ForEach(names, id: \\.self) { name in Text(name) }; Text(\"After\") }"),
        ListRowCase(name: "List(items)", list: "List(items) { item in Text(\"Row \\(item.id)\") }"),
        ListRowCase(name: "List(names, id:)", list: "List(names, id: \\.self) { name in Text(name) }"),
        ListRowCase(name: "List(range, id:)", list: "List(0..<40, id: \\.self) { number in Text(\"Row \\(number)\") }"),
        ListRowCase(name: "badges", list: "List { ForEach(0..<40, id: \\.self) { number in Text(\"Row \\(number)\").badge(number) } }"),
        ListRowCase(name: "swipe actions on macOS", list: "List { ForEach(0..<40, id: \\.self) { number in Text(\"Row \\(number)\").swipeActions { Button(\"Flag\") { } } } }"),
        ListRowCase(name: "a styled, searchable, refreshable list", list: "NavigationStack { List { ForEach(0..<40, id: \\.self) { number in Text(\"Row \\(number)\") } }.listStyle(.plain).searchable(text: $query).refreshable { } }"),
        ListRowCase(name: "Form on iOS", list: "Form { Section { ForEach(0..<40, id: \\.self) { number in Text(\"Row \\(number)\") } } }", platform: .iOS),
        ListRowCase(name: "List on iOS", list: "List { ForEach(0..<40, id: \\.self) { number in Text(\"Row \\(number)\") } }", platform: .iOS),
    ]

    @MainActor
    @Test(arguments: lazyLists)
    func aForEachInAListIsLazyAndDrawnAsAListRow(_ list: ListRowCase) throws {
        guard let node = render(listProgram(list.list), platform: list.platform) else { return }
        let sites = lazySites(in: node)
        #expect(sites.count == 1)
        #expect(sites.allSatisfy { $0.int(6) == 1 })
        #expect(eagerRows(in: node) == 0)
    }

    @MainActor
    @Test func aForEachInALazyStackIsNotDrawnAsAListRow() throws {
        guard let node = render(listProgram("ScrollView { LazyVStack { ForEach(0..<40, id: \\.self) { number in Text(\"Row \\(number)\") } } }")) else { return }
        #expect(lazySites(in: node).map { $0.int(6) } == [0])
    }

    static let eagerLists = [
        ListRowCase(name: "List(selection:)", list: "List(selection: $picked) { ForEach(0..<40, id: \\.self) { number in Text(\"Row \\(number)\") } }"),
        ListRowCase(name: "List(data, selection:)", list: "List(items, selection: $picked) { item in Text(\"Row \\(item.id)\") }"),
        ListRowCase(name: "an explicit tag", list: "List { ForEach(0..<40, id: \\.self) { number in Text(\"Row \\(number)\").tag(number) } }"),
        ListRowCase(name: "listRowBackground", list: "List { ForEach(0..<40, id: \\.self) { number in Text(\"Row \\(number)\").listRowBackground(Color.yellow) } }"),
        ListRowCase(name: "listRowInsets", list: "List { ForEach(0..<40, id: \\.self) { number in Text(\"Row \\(number)\").listRowInsets(EdgeInsets()) } }"),
        ListRowCase(name: "listRowSeparator", list: "List { ForEach(0..<40, id: \\.self) { number in Text(\"Row \\(number)\").listRowSeparator(.hidden) } }"),
        ListRowCase(name: "listRowSeparatorTint", list: "List { ForEach(0..<40, id: \\.self) { number in Text(\"Row \\(number)\").listRowSeparatorTint(.red) } }"),
        ListRowCase(name: "listItemTint", list: "List { ForEach(0..<40, id: \\.self) { number in Text(\"Row \\(number)\").listItemTint(.red) } }"),
        ListRowCase(name: "listSectionSeparator", list: "List { ForEach(0..<40, id: \\.self) { number in Text(\"Row \\(number)\").listSectionSeparator(.hidden) } }"),
        ListRowCase(name: "a trait modifier in a child view's body", list: "List { ForEach(0..<40, id: \\.self) { number in TintedRow(number: number) } }"),
        ListRowCase(name: "DisclosureGroup", list: "List { ForEach(0..<40, id: \\.self) { number in DisclosureGroup(\"Row \\(number)\") { Text(\"Inside\") } } }"),
        ListRowCase(name: "onChange on macOS", list: "List { ForEach(0..<40, id: \\.self) { number in Text(\"Row \\(number)\").onChange(of: counter) { } } }"),
        ListRowCase(name: "swipe actions on iOS", list: "List { ForEach(0..<40, id: \\.self) { number in Text(\"Row \\(number)\").swipeActions { Button(\"Flag\") { } } } }", platform: .iOS),
        ListRowCase(name: "Form on macOS", list: "Form { Section { ForEach(0..<40, id: \\.self) { number in Text(\"Row \\(number)\") } } }"),
        ListRowCase(name: "onDelete", list: "List { ForEach(items) { item in Text(\"Row \\(item.id)\") }.onDelete { offsets in items.remove(atOffsets: offsets) } }", rows: 80),
        ListRowCase(name: "a ForEach placed through a child view", list: "List { ChildRows() }"),
        ListRowCase(name: "List over bindings", list: "List($items) { $item in Text(\"Row \\(item.id)\") }"),
        ListRowCase(name: "a NavigationLink row", list: "NavigationStack { List { ForEach(0..<40, id: \\.self) { number in NavigationLink(value: number) { Text(\"Row \\(number)\") } } }.navigationDestination(for: Int.self) { Text(\"Detail \\($0)\") } }"),
    ]

    @MainActor
    @Test(arguments: eagerLists)
    func aListRowThatCannotBeExactKeepsTodaysEagerRows(_ list: ListRowCase) throws {
        let extra = """
        struct TintedRow: View {
            let number: Int
            var body: some View { Text("Row \\(number)").listRowBackground(Color.mint) }
        }
        struct ChildRows: View {
            var body: some View {
                ForEach(0..<40, id: \\.self) { number in Text("Row \\(number)") }
            }
        }
        """
        guard let node = render(listProgram(list.list, extra: extra), platform: list.platform) else { return }
        #expect(lazySites(in: node).isEmpty)
        #expect(eagerRows(in: node) == list.rows)
    }

    @MainActor
    @Test func fiftyThousandListRowsRunWhereTheEagerPathStoppedAtTheNodeLimit() throws {
        guard let node = render(listProgram("List(0..<50_000, id: \\.self) { number in HStack { Text(\"Row \\(number)\"); Spacer(); Text(\"x\") } }")) else { return }
        #expect(lazySites(in: node).first?.int(1) == 50_000)
    }

    @MainActor
    @Test func aListOverMoreThanTheRowCapStopsWithATypedTrap() throws {
        guard case .compiled(let program) = compileProgram(source: listProgram("List(0..<100_001, id: \\.self) { number in Text(\"Row \\(number)\") }"), platform: .macOS) else {
            Issue.record("rejected")
            return
        }
        let session = ProgramSession(program, lazyRows: .onDemand)
        defer { _ = session.close() }
        guard case .trapped(let trap) = session.outcome else {
            Issue.record("expected a trap, got \(session.outcome)")
            return
        }
        #expect(trap.cause == .tooManyLazyRows)
    }

    @MainActor
    @Test func aLazySiteCountsAsOneRowOfAnIOSForm() throws {
        let extra = """
        struct StaticRows: View {
            var body: some View {
                ForEach(0..<150, id: \\.self) { number in Text("Static \\(number)") }
            }
        }
        """
        let source = listProgram("Form { Section { ForEach(0..<5_000, id: \\.self) { number in Text(\"Row \\(number)\") } }; Section { StaticRows() } }", extra: extra)
        guard let node = render(source, platform: .iOS) else { return }
        #expect(lazySites(in: node).count == 1)
        #expect(eagerRows(in: node) == 150)
    }
}
