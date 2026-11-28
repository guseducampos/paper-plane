@testable import Engine
import EngineBytecode
import EngineVM
import Testing

private func lazyNodes(in node: ViewNode) -> [ViewNode] {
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

private func eagerRowCount(in node: ViewNode) -> Int {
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

private func texts(in node: ViewNode) -> [String] {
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

private func firstAction(in node: ViewNode) -> Int? {
    for argument in node.arguments {
        switch argument {
        case .action(let id)?: return id
        case .view(let child)?: if let found = firstAction(in: child) { return found }
        case .views(let children)?: for child in children { if let found = firstAction(in: child) { return found } }
        default: break
        }
    }
    return nil
}

private func firstBoolBinding(in node: ViewNode) -> Int? {
    for argument in node.arguments {
        switch argument {
        case .boolBinding(let id, _)?: return id
        case .view(let child)?: if let found = firstBoolBinding(in: child) { return found }
        case .views(let children)?: for child in children { if let found = firstBoolBinding(in: child) { return found } }
        default: break
        }
    }
    return nil
}

private func compiled(_ source: String) throws -> CompiledProgram {
    guard case .compiled(let program) = compileProgram(source: source) else {
        Issue.record("rejected: \(runProgram(source: source).outcome)")
        throw CancellationError()
    }
    return program
}

private func rowsProgram(_ forEach: String, container: String = "LazyVStack", row: String = "Text(verbatim: \"Row \\(number)\")", extra: String = "") -> String {
    """
    import SwiftUI

    \(extra)

    struct ContentView: View {
        @State private var counter = 0
        @State private var items = (0..<300).map { Item(id: $0) }
        private let names = (0..<300).map { "Name \\($0)" }

        var body: some View {
            VStack {
                Button("Counter \\(counter)") { counter += 1 }
                ScrollView {
                    \(container) {
                        \(forEach) { number in
                            \(row)
                        }
                    }
                }
            }
        }
    }

    struct Item: Identifiable, Hashable {
        let id: Int
    }
    """
}

@Suite struct LazyRowFormTests {
    @Test(arguments: [
        ("ForEach(0..<5000, id: \\.self)", "LazyVStack", "Text(\"Row \\(number)\")"),
        ("ForEach(0..<5000)", "LazyHStack", "Text(\"Row \\(number)\")"),
        ("ForEach(items)", "LazyVGrid(columns: [GridItem(.flexible())])", "Text(\"Row \\(number.id)\")"),
        ("ForEach(names, id: \\.self)", "LazyHGrid(rows: [GridItem(.flexible())])", "Text(number)"),
        ("ForEach(items, id: \\.id)", "LazyVStack", "Text(\"Row \\(number.id)\")"),
    ])
    func aForEachDirectlyInALazyContainerIsLazy(forEach: String, container: String, row: String) throws {
        let session = ProgramSession(try compiled(rowsProgram(forEach, container: container, row: row)))
        guard case .rendered(let node) = session.outcome else {
            Issue.record("did not render: \(session.outcome)")
            return
        }
        #expect(lazyNodes(in: node).count == 1)
        #expect(eagerRowCount(in: node) == 0)
        _ = session.close()
    }

    @Test(arguments: ["VStack", "List", "Form"])
    func aForEachInAnotherContainerStaysEager(container: String) throws {
        let session = ProgramSession(try compiled(rowsProgram("ForEach(0..<30, id: \\.self)", container: container)))
        guard case .rendered(let node) = session.outcome else {
            Issue.record("did not render: \(session.outcome)")
            return
        }
        #expect(lazyNodes(in: node).isEmpty)
        #expect(eagerRowCount(in: node) == 30)
        _ = session.close()
    }

    @Test func aForEachPlacedThroughAChildViewStaysEager() throws {
        let source = """
        import SwiftUI

        struct ChildRows: View {
            var body: some View {
                ForEach(0..<30, id: \\.self) { number in
                    Text("\\(number)")
                }
            }
        }

        struct ContentView: View {
            var body: some View {
                ScrollView {
                    LazyVStack {
                        ChildRows()
                    }
                }
            }
        }
        """
        let session = ProgramSession(try compiled(source))
        guard case .rendered(let node) = session.outcome else {
            Issue.record("did not render: \(session.outcome)")
            return
        }
        #expect(lazyNodes(in: node).isEmpty)
        #expect(eagerRowCount(in: node) == 30)
        _ = session.close()
    }

    @Test(arguments: [
        "Text(\"\\(number)\").sheet(isPresented: .constant(false)) { Text(\"Sheet\") }",
        "Text(\"\\(number)\").navigationTitle(\"Title\")",
        "Text(\"\\(Tally.count)\")",
        "WritingRow(number: number)",
        "ShapeRow()",
        "Text(\"a \\(number)\"); Text(\"b\")",
        "if number >= 0 { Text(\"\\(number)\") }",
        "Group { Text(\"\\(number)\") }",
    ])
    func rowsThatCannotBeBuiltLaterStayEager(row: String) throws {
        let extra = """
        var tallyStorage = 0
        enum Tally { static var count: Int { tallyStorage } }
        struct WritingRow: View {
            let number: Int
            @State private var seen = 0
            var body: some View {
                seen = number
                return Text("\\(number)")
            }
        }
        struct Wedge: Shape {
            func path(in rect: CGRect) -> Path { Path(rect) }
        }
        struct ShapeRow: View {
            var body: some View { Wedge().fill(.red) }
        }
        """
        guard case .compiled(let program) = compileProgram(source: rowsProgram("ForEach(0..<20, id: \\.self)", row: row, extra: extra)) else {
            return
        }
        let session = ProgramSession(program)
        guard case .rendered(let node) = session.outcome else {
            Issue.record("did not render: \(session.outcome)")
            return
        }
        #expect(lazyNodes(in: node).isEmpty)
        #expect(eagerRowCount(in: node) == 20)
        _ = session.close()
    }

    @Test func aForEachOverBindingsStaysEager() throws {
        let source = """
        import SwiftUI

        struct Item: Identifiable {
            let id: Int
            var done = false
        }

        struct ContentView: View {
            @State private var items = (0..<20).map { Item(id: $0) }

            var body: some View {
                ScrollView {
                    LazyVStack {
                        ForEach($items) { $item in
                            Toggle("\\(item.id)", isOn: $item.done)
                        }
                    }
                }
            }
        }
        """
        let session = ProgramSession(try compiled(source))
        guard case .rendered(let node) = session.outcome else {
            Issue.record("did not render: \(session.outcome)")
            return
        }
        #expect(lazyNodes(in: node).isEmpty)
        #expect(eagerRowCount(in: node) == 20)
        _ = session.close()
    }

    @Test func aRangeBeyondTheRowCapStopsWithATypedTrap() throws {
        let session = ProgramSession(try compiled(rowsProgram("ForEach(0..<(maximumRows + 1), id: \\.self)", extra: "let maximumRows = \(maximumLazyRows)")))
        guard case .trapped(let trap) = session.outcome else {
            Issue.record("expected a trap, got \(session.outcome)")
            return
        }
        #expect(trap.cause == .tooManyLazyRows)
        #expect(trap.line == 15)
        _ = session.close()
    }

    @Test func aRangeAtTheRowCapRenders() throws {
        let session = ProgramSession(try compiled(rowsProgram("ForEach(0..<maximumRows, id: \\.self)", extra: "let maximumRows = \(maximumLazyRows)")))
        guard case .rendered(let node) = session.outcome else {
            Issue.record("did not render: \(session.outcome)")
            return
        }
        #expect(lazyNodes(in: node).first?.int(1) == maximumLazyRows)
        _ = session.close()
    }
}

extension OneAtATimeOnTheMainActor {
@MainActor
@Suite(.serialized, .timeLimit(.minutes(2)))
struct LazyRowSessionTests {
    private func lazySite(_ session: ProgramSession) -> (site: Int, node: ViewNode)? {
        guard case .rendered(let root) = session.outcome, let node = lazyNodes(in: root).first, let site = node.int(3) else { return nil }
        return (site, node)
    }

    private func build(_ session: ProgramSession, site: Int, index: Int, key: LazyRowKey? = nil) -> (generation: Int, outcome: LazyRowOutcome) {
        let rowKey = key ?? .number(index)
        let generation = session.leaseLazyRow(site: site, key: rowKey, index: index)
        return (generation, session.buildLazyRow(LazyRowRequest(site: site, index: index, key: rowKey, generation: generation)))
    }

    @Test func aRowIsBuiltOnDemandAndJoinsTheTreeOnceLeased() async throws {
        let row = "HStack { Text(verbatim: \"Row \\(number)\"); Toggle(\"On\", isOn: .constant(false)) }"
        let session = ProgramSession(try compiled(rowsProgram("ForEach(0..<5000, id: \\.self)", row: row)))
        let (site, first) = try #require(lazySite(session))
        #expect(first.views(5).isEmpty)
        let (generation, outcome) = build(session, site: site, index: 42)
        guard case .built(let built) = outcome else {
            Issue.record("expected a row, got \(outcome)")
            return
        }
        #expect(texts(in: built).contains("Row 42"))
        #expect(built.int(4) == generation)
        _ = await session.handle([.refreshLazyRows])
        let (_, refreshed) = try #require(lazySite(session))
        #expect(refreshed.views(5).count == 1)
        #expect(refreshed.views(5).first.map { texts(in: $0) }?.contains("Row 42") == true)
        session.releaseLazyRow(site: site, key: .number(42), generation: generation)
        _ = await session.handle([.refreshLazyRows])
        let (_, released) = try #require(lazySite(session))
        #expect(released.views(5).isEmpty)
        #expect(await session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func aRowKeepsItsStateWhileLeasedAndStartsFreshWithANewLease() async throws {
        let extra = """
        struct CountingRow: View {
            let number: Int
            @State private var taps = 0
            var body: some View {
                Button(action: { taps += 1 }) { Text(verbatim: "Row \\(number) taps \\(taps)") }
            }
        }
        """
        let session = ProgramSession(try compiled(rowsProgram("ForEach(0..<5000, id: \\.self)", row: "CountingRow(number: number)", extra: extra)))
        let (site, _) = try #require(lazySite(session))
        let (generation, outcome) = build(session, site: site, index: 7)
        guard case .built(let row) = outcome, let tap = firstAction(in: row) else {
            Issue.record("expected a row with a button, got \(outcome)")
            return
        }
        _ = await session.handle([.action(tap)])
        let (_, afterTap) = try #require(lazySite(session))
        #expect(afterTap.views(5).first.map { texts(in: $0) }?.contains("Row 7 taps 1") == true)
        let recreated = session.leaseLazyRow(site: site, key: .number(7), index: 7)
        #expect(recreated != generation)
        session.releaseLazyRow(site: site, key: .number(7), generation: generation)
        guard case .built(let fresh) = session.buildLazyRow(LazyRowRequest(site: site, index: 7, key: .number(7), generation: recreated)) else {
            Issue.record("expected a fresh row")
            return
        }
        #expect(texts(in: fresh).contains("Row 7 taps 0"))
        _ = session.close()
    }

    @Test func aRequestDuringAParkedBatchIsDeferredAndTheBatchBuildsTheRow() async throws {
        let source = """
        import SwiftUI

        struct ContentView: View {
            @State private var total = 0

            var body: some View {
                VStack {
                    Button("Work \\(total)") {
                        var sum = 0
                        for index in 0..<3_000_000 {
                            sum = (sum + index) % 1_000_003
                        }
                        total = sum
                    }
                    ScrollView {
                        LazyVStack {
                            ForEach(0..<5000, id: \\.self) { number in
                                Text(verbatim: "Row \\(number) total \\(total)")
                            }
                        }
                    }
                }
            }
        }
        """
        let session = ProgramSession(try compiled(source))
        let (site, root) = try #require(lazySite(session))
        guard case .rendered(let tree) = session.outcome, let work = firstAction(in: tree) else {
            Issue.record("no button")
            return
        }
        _ = root
        let batch = Task { await session.handle([.action(work)], slice: .milliseconds(1)) }
        while !session.isHandling {
            await Task.yield()
        }
        let (_, outcome) = build(session, site: site, index: 3)
        guard case .deferredUntilTheBatchEnds = outcome else {
            Issue.record("expected a deferral, got \(outcome)")
            return
        }
        _ = await batch.value
        #expect(session.lazyRowHandlers.takeDeferredDuringABatch())
        let (_, after) = try #require(lazySite(session))
        #expect(after.views(5).count == 1)
        #expect(after.views(5).first.map { texts(in: $0) }?.contains { $0.hasPrefix("Row 3 total ") && $0 != "Row 3 total 0" } == true)
        _ = session.close()
    }

    @Test func requestsAfterTheProgramStoppedOrClosedAreRefused() async throws {
        let session = ProgramSession(try compiled(rowsProgram("ForEach(0..<5000, id: \\.self)")))
        let (site, _) = try #require(lazySite(session))
        _ = session.close()
        let (_, outcome) = build(session, site: site, index: 1)
        guard case .unavailable = outcome else {
            Issue.record("expected unavailable, got \(outcome)")
            return
        }
        session.releaseLazyRow(site: site, key: .number(1), generation: 1)
    }

    @Test func aStaleRequestFromAnotherProgramIsRefused() async throws {
        let old = ProgramSession(try compiled(rowsProgram("ForEach(0..<5000, id: \\.self)")))
        let replacement = ProgramSession(try compiled(rowsProgram("ForEach(0..<10, id: \\.self)")))
        let (site, _) = try #require(lazySite(old))
        _ = old.close()
        let outcome = replacement.buildLazyRow(LazyRowRequest(site: site, index: 4000, key: .number(4000), generation: 1))
        guard case .unavailable = outcome else {
            Issue.record("expected unavailable, got \(outcome)")
            return
        }
        #expect(replacement.failure == nil)
        _ = replacement.close()
    }

    @Test func aTrapInARowStopsTheProgramOnlyWhenTheRowIsBuilt() async throws {
        let row = "Text(\"Row \\(number) \\(number < 4000 ? 1 : [1, 2][number])\")"
        let session = ProgramSession(try compiled(rowsProgram("ForEach(0..<5000, id: \\.self)", row: row)))
        let (site, _) = try #require(lazySite(session))
        guard case .built = build(session, site: site, index: 10).outcome else {
            Issue.record("row 10 should build")
            return
        }
        #expect(session.failure == nil)
        guard case .unavailable = build(session, site: site, index: 4001).outcome else {
            Issue.record("row 4001 should trap")
            return
        }
        #expect(session.failure?.reason == .indexOutOfRange)
        #expect(session.failure?.line == 16, "\(String(describing: session.failure))")
        _ = session.close()
    }

    @Test func aRowPastItsOwnStepBudgetStopsWithATypedTrap() async throws {
        let extra = """
        func slowLabel(_ number: Int) -> String {
            var sum = 0
            for index in 0..<(number == 9 ? 5_000_000 : 10) {
                sum = (sum + index) % 7
            }
            return "Row \\(number) \\(sum)"
        }
        """
        let session = ProgramSession(try compiled(rowsProgram("ForEach(0..<5000, id: \\.self)", row: "Text(slowLabel(number))", extra: extra)))
        let (site, _) = try #require(lazySite(session))
        guard case .built = build(session, site: site, index: 8).outcome else {
            Issue.record("row 8 should build")
            return
        }
        guard case .unavailable = build(session, site: site, index: 9).outcome else {
            Issue.record("row 9 should stop the program")
            return
        }
        #expect(session.failure?.reason == .lazyRowTooSlow)
        #expect(session.failure?.line == 6, "\(String(describing: session.failure))")
        _ = session.close()
    }

    @Test func rowsPastTheTurnBudgetWaitForTheNextTurn() async throws {
        let extra = """
        func busyLabel(_ number: Int) -> String {
            var sum = 0
            for index in 0..<200_000 {
                sum = (sum + index) % 7
            }
            return "Row \\(number) \\(sum)"
        }
        """
        let session = ProgramSession(try compiled(rowsProgram("ForEach(0..<5000, id: \\.self)", row: "Text(busyLabel(number))", extra: extra)))
        let (site, _) = try #require(lazySite(session))
        session.finishLazyRowTurn()
        var built = 0
        var deferred: Int?
        for index in 0..<40 {
            switch build(session, site: site, index: index).outcome {
            case .built: built += 1
            case .deferredToTheNextTurn: deferred = deferred ?? index
            default: Issue.record("unexpected outcome for row \(index)")
            }
        }
        #expect(built > 0 && built < 40)
        let first = try #require(deferred)
        session.finishLazyRowTurn()
        let generation = session.leaseLazyRow(site: site, key: .number(first), index: first)
        guard case .built = session.buildLazyRow(LazyRowRequest(site: site, index: first, key: .number(first), generation: generation)) else {
            Issue.record("a deferred row should build on the next turn")
            return
        }
        #expect(session.failure == nil)
        _ = session.close()
    }

    @Test func rowsBuiltOnDemandCountTowardTheNodeLimitUntilTheTreeIsRebuilt() async throws {
        let row = "VStack { " + (0..<60).map { "Text(\"\\(number) \($0)\")" }.joined(separator: "; ") + " }"
        let session = ProgramSession(try compiled(rowsProgram("ForEach(0..<5000, id: \\.self)", row: row)))
        let (site, _) = try #require(lazySite(session))
        var stoppedAt: Int?
        for index in 0..<400 {
            if case .unavailable = build(session, site: site, index: index).outcome {
                stoppedAt = index
                break
            }
        }
        let stop = try #require(stoppedAt)
        #expect(stop > 120 && stop < 200, "stopped at \(stop)")
        #expect(session.failure?.reason == .viewTreeTooLarge)
        _ = session.close()
    }

    @Test func aRefreshResetsTheCountOfRowsBuiltOnDemand() async throws {
        let row = "VStack { " + (0..<60).map { "Text(\"\\(number) \($0)\")" }.joined(separator: "; ") + " }"
        let session = ProgramSession(try compiled(rowsProgram("ForEach(0..<5000, id: \\.self)", row: row)))
        let (site, _) = try #require(lazySite(session))
        for round in 0..<6 {
            var leases: [(Int, Int)] = []
            for index in (round * 100)..<(round * 100 + 100) {
                let (generation, outcome) = build(session, site: site, index: index)
                guard case .built = outcome else {
                    Issue.record("row \(index) did not build: \(String(describing: session.failure))")
                    return
                }
                leases.append((index, generation))
            }
            for (index, generation) in leases {
                session.releaseLazyRow(site: site, key: .number(index), generation: generation)
            }
            _ = await session.handle([.refreshLazyRows])
        }
        #expect(session.failure == nil)
        #expect(session.leasedLazyRowCount == 0)
        #expect(await session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func scrollingThousandsOfRowsInAndOutLeavesNothingBehind() async throws {
        let extra = """
        struct StatefulRow: View {
            let item: Item
            @State private var isOn = false
            var body: some View {
                Toggle("Row \\(item.id)", isOn: $isOn)
            }
        }
        """
        let session = ProgramSession(try compiled(rowsProgram("ForEach(items)", row: "StatefulRow(item: number)", extra: extra)))
        let (site, _) = try #require(lazySite(session))
        let baseline = session.machine.heapStatistics.liveObjects
        for round in 0..<20 {
            var leases: [(Int, Int)] = []
            for index in 0..<300 where index % 20 == round {
                let (generation, outcome) = build(session, site: site, index: index, key: .number(index))
                guard case .built(let row) = outcome else {
                    Issue.record("row \(index) did not build")
                    return
                }
                if let binding = firstBoolBinding(in: row) {
                    _ = await session.handle([.write(binding, .bool(true))])
                }
                leases.append((index, generation))
            }
            for (index, generation) in leases {
                session.releaseLazyRow(site: site, key: .number(index), generation: generation)
            }
            _ = await session.handle([.refreshLazyRows])
        }
        #expect(session.machine.heapStatistics.liveObjects < baseline + 50)
        #expect(await session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func aRowRealizedDuringAnEarlierAnimationGroupIsBuiltFromTheFinalState() async throws {
        let source = """
        import SwiftUI

        struct ContentView: View {
            @State private var stage = 0
            @State private var label = "first"

            var body: some View {
                VStack {
                    Button("Advance") {
                        withAnimation { stage = 1 }
                        label = "final"
                    }
                    ScrollView {
                        LazyVStack {
                            ForEach(0..<5000, id: \\.self) { number in
                                Text(verbatim: "Row \\(number) \\(stage) \\(label)")
                            }
                        }
                    }
                }
            }
        }
        """
        let session = ProgramSession(try compiled(source))
        guard case .rendered(let tree) = session.outcome, let advance = firstAction(in: tree) else {
            Issue.record("no button")
            return
        }
        let (site, _) = try #require(lazySite(session))
        _ = await session.handle([.action(advance)])
        let publication = session.takePublication()
        #expect(publication.steps.count == 1)
        guard case .built(let row) = build(session, site: site, index: 5).outcome else {
            Issue.record("row did not build")
            return
        }
        #expect(texts(in: row).contains("Row 5 1 final"))
        _ = session.close()
    }
}
}
