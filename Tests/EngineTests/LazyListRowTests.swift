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

private let implicitTagNode = -29

private func taggedEagerRows(in node: ViewNode) -> Int {
    var count = 0
    func visit(_ node: ViewNode) {
        if node.api == forEachViewAPI { count += node.views(0).flatMap { $0.views(1) }.filter { $0.api == implicitTagNode }.count }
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
        @State private var path: [Int] = []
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

private let valueLinkList = "NavigationStack { List { ForEach(0..<40, id: \\.self) { number in NavigationLink(value: number) { Text(\"Row \\(number)\") } } }.navigationDestination(for: Int.self) { Text(\"Detail \\($0)\") } }"

private let linkRowView = """
struct LinkRow: View {
    let item: Item
    var body: some View {
        NavigationLink(value: item) { Text("Row \\(item.id)") }
    }
}
"""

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
        ListRowCase(name: "a List beside a Picker", list: "Picker(\"Pick\", selection: $counter) { Text(\"A\").tag(0); Text(\"B\").tag(1) }; List(0..<40, id: \\.self) { number in Text(\"Row \\(number)\") }"),
        ListRowCase(name: "a ForEach in a List beside a Picker", list: "Picker(\"Pick\", selection: $counter) { Text(\"A\").tag(0) }; List { ForEach(items) { item in Text(\"Row \\(item.id)\") } }"),
        ListRowCase(name: "NavigationLink(value:) rows", list: valueLinkList),
        ListRowCase(name: "NavigationLink(value:) rows on iOS", list: valueLinkList, platform: .iOS),
        ListRowCase(
            name: "rows led by an image, as in Conformance/iOS/Rendered/lazy-list-rows-with-a-leading-image.swift, on iOS",
            list: "List { ForEach(items) { item in HStack { Image(systemName: \"car.fill\").foregroundStyle(.white).frame(width: 32, height: 32).background(Color.blue.gradient, in: .rect(cornerRadius: 8)); VStack(alignment: .leading) { Text(\"Row \\(item.id)\"); Text(\"Detail\").font(.caption) }; Spacer(); Text(Double(item.id), format: .currency(code: \"USD\")).monospacedDigit() } } }",
            platform: .iOS
        ),
        ListRowCase(name: "NavigationLink(value:) rows of a child view over data", list: "NavigationStack { List(items) { item in LinkRow(item: item) }.navigationDestination(for: Item.self) { Text(\"Detail \\($0.id)\") } }"),
        ListRowCase(name: "deleteDisabled in a list without onDelete", list: "List { ForEach(0..<40, id: \\.self) { number in Text(\"Row \\(number)\").deleteDisabled(true) } }"),
        ListRowCase(name: "onDelete", list: "List { ForEach(items) { item in Text(\"Row \\(item.id)\") }.onDelete { offsets in items.remove(atOffsets: offsets) } }"),
        ListRowCase(name: "onDelete and onMove on iOS", list: "List { ForEach(items) { item in Text(\"Row \\(item.id)\") }.onDelete { offsets in items.remove(atOffsets: offsets) }.onMove { source, destination in items.move(fromOffsets: source, toOffset: destination) } }", platform: .iOS),
        ListRowCase(name: "onDelete and onMove in a Form on iOS", list: "Form { ForEach(items) { item in Text(\"Row \\(item.id)\") }.onDelete { offsets in items.remove(atOffsets: offsets) }.onMove { source, destination in items.move(fromOffsets: source, toOffset: destination) } }", platform: .iOS),
        ListRowCase(name: "onMove", list: "List { ForEach(items) { item in Text(\"Row \\(item.id)\") }.onMove { source, destination in items.move(fromOffsets: source, toOffset: destination) } }"),
        ListRowCase(name: "onDelete and onMove in a Section", list: "List { Section(\"S\") { ForEach(0..<40, id: \\.self) { number in Text(\"Row \\(number)\") }.onDelete { _ in }.onMove { _, _ in } } }"),
        ListRowCase(name: "NavigationLink(value:) rows in a NavigationStack(path:)", list: "NavigationStack(path: $path) { List(0..<40, id: \\.self) { number in NavigationLink(\"Row \\(number)\", value: number) }.navigationDestination(for: Int.self) { Text(\"Detail \\($0)\") } }"),
    ]

    @MainActor
    @Test(arguments: lazyLists)
    func aForEachInAListIsLazyAndDrawnAsAListRow(_ list: ListRowCase) throws {
        guard let node = render(listProgram(list.list, extra: linkRowView), platform: list.platform) else { return }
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
        ListRowCase(name: "deleteDisabled in an edited list", list: "List { ForEach(items) { item in Text(\"Row \\(item.id)\").deleteDisabled(item.id == 0) }.onDelete { offsets in items.remove(atOffsets: offsets) } }"),
        ListRowCase(name: "moveDisabled in an edited list", list: "List { ForEach(items) { item in Text(\"Row \\(item.id)\").moveDisabled(item.id == 0) }.onMove { source, destination in items.move(fromOffsets: source, toOffset: destination) } }"),
        ListRowCase(name: "onDelete in a lazy stack", list: "ScrollView { LazyVStack { ForEach(items) { item in Text(\"Row \\(item.id)\") }.onDelete { offsets in items.remove(atOffsets: offsets) } } }"),
        ListRowCase(name: "a ForEach placed through a child view", list: "List { ChildRows() }"),
        ListRowCase(name: "List over bindings", list: "List($items) { $item in Text(\"Row \\(item.id)\") }"),
        ListRowCase(name: "a NavigationLink row with a destination", list: "NavigationStack { List { ForEach(0..<40, id: \\.self) { number in NavigationLink { Text(\"Detail \\(number)\") } label: { Text(\"Row \\(number)\") } } } }"),
        ListRowCase(
            name: "plain rows beside a link in a NavigationSplitView sidebar",
            list: "NavigationSplitView { List { NavigationLink { Text(\"Detail\") } label: { Text(\"Link\") }; ForEach(0..<40, id: \\.self) { number in Text(\"Row \\(number)\") } } } detail: { Text(\"None\") }"
        ),
        ListRowCase(
            name: "NavigationLink rows in a NavigationSplitView sidebar",
            list: "NavigationSplitView { List { ForEach(0..<40, id: \\.self) { number in NavigationLink { Text(\"Detail \\(number)\") } label: { Text(\"Row \\(number)\") } } } } detail: { Text(\"None\") }"
        ),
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
    @Test(arguments: [
        ListRowCase(name: "listRowBackground", list: "List { ForEach(0..<40, id: \\.self) { number in Text(\"Row \\(number)\").listRowBackground(Color.yellow) } }"),
        ListRowCase(name: "swipe actions on iOS", list: "List { ForEach(0..<40, id: \\.self) { number in Text(\"Row \\(number)\").swipeActions { Button(\"Flag\") { } } } }", platform: .iOS),
    ])
    func anEagerListFallbackBesideAPickerKeepsItsImplicitTags(_ list: ListRowCase) throws {
        let picker = "Picker(\"Pick\", selection: $counter) { Text(\"A\").tag(0); Text(\"B\").tag(1) }; "
        guard let node = render(listProgram(picker + list.list), platform: list.platform) else { return }
        #expect(lazySites(in: node).isEmpty)
        #expect(eagerRows(in: node) == 40)
        #expect(taggedEagerRows(in: node) == 40)
    }

    @MainActor
    @Test func aLazyListBesideAPickerDrawsItsRowsWithoutImplicitTags() throws {
        let picker = "Picker(\"Pick\", selection: $counter) { Text(\"A\").tag(0); Text(\"B\").tag(1) }; "
        guard let node = render(listProgram(picker + "List(0..<40, id: \\.self) { number in Text(\"Row \\(number)\") }")) else { return }
        #expect(lazySites(in: node).count == 1)
        #expect(taggedEagerRows(in: node) == 0)
    }

    @MainActor
    @Test func listRowsAtTheListCapRunWhereTheEagerPathStoppedAtTheNodeLimit() throws {
        guard let node = render(listProgram("List(0..<\(maximumLazyListRows), id: \\.self) { number in HStack { Text(\"Row \\(number)\"); Spacer(); Text(\"x\") } }")) else { return }
        #expect(lazySites(in: node).first?.int(1) == maximumLazyListRows)
    }

    @MainActor
    @Test(arguments: [
        "List(0..<\(maximumLazyListRows + 1), id: \\.self) { number in Text(\"Row \\(number)\") }",
        "List { ForEach(0..<\(maximumLazyListRows + 1), id: \\.self) { number in Text(\"Row \\(number)\") } }",
    ])
    func aListOverMoreThanTheListRowCapStopsWithATypedTrap(_ list: String) throws {
        expectTooManyLazyRows(listProgram(list), platform: .macOS)
    }

    @MainActor
    @Test func anIOSFormOverMoreThanTheListRowCapStopsWithATypedTrap() throws {
        expectTooManyLazyRows(listProgram("Form { Section { ForEach(0..<\(maximumLazyListRows + 1), id: \\.self) { number in Text(\"Row \\(number)\") } } }"), platform: .iOS)
    }

    @MainActor
    @Test func aLazyStackOverTheListRowCapStillRenders() throws {
        guard let node = render(listProgram("ScrollView { LazyVStack { ForEach(0..<50_000, id: \\.self) { number in Text(\"Row \\(number)\") } } }")) else { return }
        #expect(lazySites(in: node).first?.int(1) == 50_000)
    }

    @MainActor
    private func expectTooManyLazyRows(_ source: String, platform: TargetPlatform) {
        guard case .compiled(let program) = compileProgram(source: source, platform: platform) else {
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
        #expect(trap.cause?.message.contains("\(maximumLazyListRows)") == true)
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

private let navigationLinkNode = -22

private func links(in node: ViewNode) -> [ViewNode] {
    var found: [ViewNode] = []
    func visit(_ node: ViewNode) {
        if node.api == navigationLinkNode { found.append(node) }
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

private func strings(in node: ViewNode) -> [String] {
    var found: [String] = []
    func visit(_ node: ViewNode) {
        for argument in node.arguments {
            switch argument {
            case .string(let text)?: found.append(text)
            case .view(let child)?: visit(child)
            case .views(let children)?: children.forEach(visit)
            default: break
            }
        }
    }
    visit(node)
    return found
}

private func action(in node: ViewNode) -> Int? {
    for argument in node.arguments {
        switch argument {
        case .action(let id)?: return id
        case .view(let child)?: if let found = action(in: child) { return found }
        case .views(let children)?: for child in children { if let found = action(in: child) { return found } }
        default: break
        }
    }
    return nil
}

private let heavyLinkRows = """
import SwiftUI

func weight(_ number: Int) -> Int {
    var total = 0
    for step in 0..<(number >= 4000 ? 20_000 : 1) {
        total += step % 7
    }
    return total + number
}

struct HeavyRow: View {
    let number: Int

    var body: some View {
        NavigationLink(value: number) { Text("Row \\(number) \\(weight(number))") }
    }
}

struct OutsideLink: View {
    var body: some View {
        NavigationLink(value: -1) { Text("Outside") }
    }
}

struct ContentView: View {
    @State private var counter = 0

    var body: some View {
        VStack {
            Button("Counter \\(counter)") { counter += 1 }
            OutsideLink()
            NavigationStack {
                List {
                    ForEach(0..<5000, id: \\.self) { number in
                        HeavyRow(number: number)
                    }
                }
                .navigationDestination(for: Int.self) { number in
                    Text("Detail \\(number)")
                }
            }
        }
    }
}
"""

private let heavyLinkRowsOnAPushedScreen = """
import SwiftUI

func weight(_ number: Int) -> Int {
    var total = 0
    for step in 0..<(number >= 4000 ? 20_000 : 1) {
        total += step % 7
    }
    return total + number
}

struct HeavyRow: View {
    let number: Int

    var body: some View {
        NavigationLink(value: number) { Text("Row \\(number) \\(weight(number))") }
    }
}

struct Probe: View {
    @Environment(\\.dismiss) private var dismiss

    var body: some View {
        Text("Probe")
    }

    func close() {
        dismiss()
    }
}

struct ContentView: View {
    @State private var path: [Int] = [1]

    var body: some View {
        VStack {
            Button("Close") { Probe().close() }
            Text(verbatim: "path \\(path.count)")
            NavigationStack(path: $path) {
                Text("Root")
                    .navigationDestination(for: Int.self) { _ in
                        List {
                            ForEach(0..<5000, id: \\.self) { number in
                                HeavyRow(number: number)
                            }
                        }
                    }
            }
        }
    }
}
"""

private func dismissRowsOnAPushedScreen(rows: String, declarations: String) -> String {
    """
    import SwiftUI

    struct DismissRow: View {
        @Environment(\\.dismiss) private var dismiss
        let number: Int

        var body: some View {
            Button("Row \\(number)") { dismiss() }
        }
    }

    \(declarations)

    struct ContentView: View {
        @State private var path: [Int] = [1]

        var body: some View {
            VStack {
                Text(verbatim: "path \\(path.count)")
                NavigationStack(path: $path) {
                    Text("Root")
                        .navigationDestination(for: Int.self) { _ in
                            List(0..<5000, id: \\.self) { number in
                                \(rows)
                            }
                        }
                }
            }
        }
    }
    """
}

private let dismissRowsDirectly = dismissRowsOnAPushedScreen(rows: "DismissRow(number: number)", declarations: "")

private let dismissActionCreatedByAMutatingMethod = dismissRowsOnAPushedScreen(
    rows: "Text(\"Row \\(holderNumber(number))\")",
    declarations: """
    struct Builder {
        var mark = 0

        mutating func make(_ number: Int) -> Int {
            let probe = DismissRow(number: number)
            mark = probe.number
            return mark
        }
    }

    func holderNumber(_ number: Int) -> Int {
        var builder = Builder()
        return builder.make(number)
    }
    """
)

extension OneAtATimeOnTheMainActor {
@MainActor
@Suite(.serialized, .timeLimit(.minutes(2)))
struct LazyListLinkRowTests {
    private func session(_ source: String) throws -> ProgramSession {
        guard case .compiled(let program) = compileProgram(source: source, platform: .macOS) else {
            Issue.record("rejected: \(runProgram(source: source).outcome)")
            throw CancellationError()
        }
        let session = ProgramSession(program, lazyRows: .onDemand)
        session.lazyRowTurnLimits = .stepsOnly
        return session
    }

    private func site(_ session: ProgramSession) -> Int? {
        guard case .rendered(let root) = session.outcome else { return nil }
        return lazySites(in: root).first?.int(3)
    }

    @Test func aValueLinkRowBuiltOnDemandFindsItsStackAndPushes() async throws {
        let source = listProgram("NavigationStack { List(0..<5000, id: \\.self) { number in NavigationLink(value: number) { Text(\"Row \\(number)\") } }.navigationDestination(for: Int.self) { Text(verbatim: \"Detail \\($0)\") } }")
        let session = try session(source)
        let site = try #require(site(session))
        guard case .rendered(let before) = session.outcome else { return }
        #expect(links(in: before).isEmpty)
        let generation = session.leaseLazyRow(site: site, key: .number(4200), index: 4200, holder: LazyRowHolder())
        guard case .built(let row) = session.buildLazyRow(LazyRowRequest(site: site, index: 4200, key: .number(4200), generation: generation)) else {
            Issue.record("the row was not built on demand")
            return
        }
        let link = try #require(links(in: row).first)
        #expect(link.bool(2) == true, "a link built on demand must see its stack as active")
        #expect(link.bool(3) == true, "a link built on demand must know it is inside a List")
        let push = try #require(action(in: link))
        _ = await session.handle([.action(push)])
        guard case .rendered(let pushed) = session.outcome else {
            Issue.record("did not render: \(session.outcome)")
            return
        }
        #expect(strings(in: pushed).contains("Detail 4200"))
        _ = session.close()
    }

    private func expectFarRowDismissesItsScreen(_ source: String) async throws {
        let session = try session(source)
        let site = try #require(site(session))
        guard case .rendered(let before) = session.outcome else { return }
        #expect(strings(in: before).contains("path 1"))
        let generation = session.leaseLazyRow(site: site, key: .number(4500), index: 4500, holder: LazyRowHolder())
        guard case .built(let row) = session.buildLazyRow(LazyRowRequest(site: site, index: 4500, key: .number(4500), generation: generation)) else {
            Issue.record("the row was not built on demand")
            return
        }
        let dismiss = try #require(action(in: row))
        _ = await session.handle([.action(dismiss)])
        guard case .rendered(let after) = session.outcome else {
            Issue.record("did not render: \(session.outcome)")
            return
        }
        #expect(strings(in: after).contains("path 0"), "the row's dismiss did not pop its screen: \(strings(in: after))")
        _ = session.close()
    }

    @Test func aRowReadingTheNavigationContextThroughAChildViewDismissesItsScreenWhenBuiltOnDemand() async throws {
        try await expectFarRowDismissesItsScreen(dismissRowsDirectly)
    }

    @Test func aRowReachingTheNavigationContextOnlyThroughAMutatingMethodCapturesIt() throws {
        guard case .compiled(let program) = compileProgram(source: dismissActionCreatedByAMutatingMethod, platform: .macOS) else {
            Issue.record("rejected: \(runProgram(source: dismissActionCreatedByAMutatingMethod).outcome)")
            return
        }
        #expect(program.program.lazyRowInvoker != nil)
        #expect(!program.program.lazyRowRestoredRefSlots.isEmpty, "the row closure restores no navigation global")
    }

    @Test func aValueLinkRowOfALazyStackBuiltOnDemandPushes() async throws {
        let source = listProgram("NavigationStack { ScrollView { LazyVStack { ForEach(0..<5000, id: \\.self) { number in NavigationLink(value: number) { Text(\"Row \\(number)\") } } } }.navigationDestination(for: Int.self) { Text(verbatim: \"Detail \\($0)\") } }")
        let session = try session(source)
        let site = try #require(site(session))
        let generation = session.leaseLazyRow(site: site, key: .number(3000), index: 3000, holder: LazyRowHolder())
        guard case .built(let row) = session.buildLazyRow(LazyRowRequest(site: site, index: 3000, key: .number(3000), generation: generation)) else {
            Issue.record("the row was not built on demand")
            return
        }
        let link = try #require(links(in: row).first)
        #expect(link.bool(2) == true)
        #expect(link.bool(3) == false, "a link in a lazy stack is not a list row")
        let push = try #require(action(in: link))
        _ = await session.handle([.action(push)])
        guard case .rendered(let pushed) = session.outcome else {
            Issue.record("did not render: \(session.outcome)")
            return
        }
        #expect(strings(in: pushed).contains("Detail 3000"))
        _ = session.close()
    }

    @Test func aDiscardedLinkRowLeavesNoNavigationStateForActionCode() async throws {
        let session = try session(heavyLinkRowsOnAPushedScreen)
        let site = try #require(site(session))
        guard case .rendered(let before) = session.outcome else { return }
        #expect(strings(in: before).contains("path 1"))
        let generation = session.leaseLazyRow(site: site, key: .number(4500), index: 4500, holder: LazyRowHolder())
        if case .built = session.buildLazyRow(LazyRowRequest(site: site, index: 4500, key: .number(4500), generation: generation)) {
            Issue.record("the heavy row should not fit one turn's steps")
        }
        let close = try #require(action(in: before))
        _ = await session.handle([.action(close)])
        guard case .rendered(let after) = session.outcome else {
            Issue.record("did not render: \(session.outcome)")
            return
        }
        #expect(strings(in: after).contains("path 1"), "a dismiss read in an action after a discarded row popped the screen: \(strings(in: after))")
        _ = session.close()
    }

    @Test func aDiscardedLinkRowLeavesNoNavigationStateBehindForTheNextRender() async throws {
        let session = try session(heavyLinkRows)
        let site = try #require(site(session))
        guard case .rendered(let before) = session.outcome else { return }
        let outside = try #require(links(in: before).first)
        #expect(outside.bool(2) == false)
        #expect(outside.bool(3) == false)
        let generation = session.leaseLazyRow(site: site, key: .number(4500), index: 4500, holder: LazyRowHolder())
        let outcome = session.buildLazyRow(LazyRowRequest(site: site, index: 4500, key: .number(4500), generation: generation))
        if case .built = outcome {
            Issue.record("the heavy row should not fit one turn's steps")
        }
        let counter = try #require(action(in: before))
        _ = await session.handle([.action(counter)])
        guard case .rendered(let after) = session.outcome else {
            Issue.record("did not render: \(session.outcome)")
            return
        }
        let outsideAfter = try #require(links(in: after).first)
        #expect(outsideAfter.bool(2) == false, "a link outside the stack drew as active after a discarded row")
        #expect(outsideAfter.bool(3) == false, "a link outside the List drew as a list row after a discarded row")
        _ = session.close()
    }
}
}
