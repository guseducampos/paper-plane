@testable import Engine
import EngineBytecode
import EngineIR
import EngineParse
import EngineResolve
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

private func onDemandSession(_ program: CompiledProgram) -> ProgramSession {
    ProgramSession(program, lazyRows: .onDemand)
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
        let session = onDemandSession(try compiled(rowsProgram(forEach, container: container, row: row)))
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
        let session = onDemandSession(try compiled(rowsProgram("ForEach(0..<30, id: \\.self)", container: container)))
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
        let session = onDemandSession(try compiled(source))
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
        "NavigationStack { Text(\"\\(number)\").navigationTitle(\"Title\") }",
        "WritingRow(number: number)",
        "ShapeRow()",
        "Text(\"a \\(number)\"); Text(\"b\")",
        "if number >= 0 { Text(\"\\(number)\") }",
        "Group { Text(\"\\(number)\") }",
        "Text(\"\\(number)\").onChange(of: number) { }",
        "Text(\"\\(number)\").animation(.default, value: number)",
    ])
    func rowsThatCannotBeBuiltLaterStayEager(row: String) throws {
        let extra = """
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
            Issue.record("the row \(row) was rejected, so it tests nothing")
            return
        }
        let session = onDemandSession(program)
        guard case .rendered(let node) = session.outcome else {
            Issue.record("did not render: \(session.outcome)")
            return
        }
        #expect(lazyNodes(in: node).isEmpty)
        #expect(eagerRowCount(in: node) == 20)
        _ = session.close()
    }

    @Test func aLazyForEachWrittenInsideAnotherOnesRowLeavesItsElementOutOfTheOuterCaptures() throws {
        let source = """
        import SwiftUI

        struct ContentView: View {
            let height = 40.0

            var body: some View {
                ScrollView {
                    LazyVStack {
                        ForEach(0..<30, id: \\.self) { shelf in
                            ScrollView(.horizontal) {
                                LazyHStack {
                                    ForEach(0..<20, id: \\.self) { number in
                                        Text("\\(shelf).\\(number)")
                                    }
                                }
                            }
                            .frame(height: height)
                        }
                    }
                }
            }
        }
        """
        let resolution = resolve(parse(source: source))
        let program = try #require(resolution.program, "\(resolution.diagnostics)")
        let builders = program.functions.filter { $0.name == "lazyRow" }
        #expect(builders.count == 2)
        for builder in builders {
            #expect(!builder.captures.contains { $0.name == "number" }, "\(builder.captures.map(\.name))")
        }
        #expect(builders.contains { $0.captures.contains { $0.name == "shelf" } })
    }

    @Test func aSessionWhoseHostAsksForNoRowsBuildsEveryLazyRowEagerly() throws {
        let session = ProgramSession(try compiled(rowsProgram("ForEach(0..<40, id: \\.self)")))
        guard case .rendered(let node) = session.outcome, let lazy = lazyNodes(in: node).first else {
            Issue.record("did not render a lazy node: \(session.outcome)")
            return
        }
        #expect(lazy.views(5).count == 40)
        #expect(lazy.views(5).allSatisfy { $0.int(4) == 0 })
        #expect(texts(in: node).contains("Row 39"))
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
        let session = onDemandSession(try compiled(source))
        guard case .rendered(let node) = session.outcome else {
            Issue.record("did not render: \(session.outcome)")
            return
        }
        #expect(lazyNodes(in: node).isEmpty)
        #expect(eagerRowCount(in: node) == 20)
        _ = session.close()
    }

    @Test func aForEachInsideAViewArgumentTheResolverProbesIsReportedOnce() throws {
        let source = """
        import SwiftUI

        func bump(_ value: inout Int) -> Int {
            value += 1
            return value
        }

        struct ContentView: View {
            var body: some View {
                var offset = 0
                return VStack {
                    Text("x").overlay(VStack { ForEach(0..<2, id: \\.self) { n in Text("\\(n) \\(offset)") } })
                    let added = bump(&offset)
                    Text("\\(added)")
                }
            }
        }
        """
        guard case .rejected(let diagnostics) = compileProgram(source: source) else {
            Issue.record("the rows read a var changed after the ForEach and should be rejected")
            return
        }
        #expect(diagnostics.count == 1, "\(diagnostics)")
        #expect(diagnostics.first?.line == 12)
    }

    @Test func aRangeBeyondTheRowCapStopsWithATypedTrap() throws {
        let session = onDemandSession(try compiled(rowsProgram("ForEach(0..<(maximumRows + 1), id: \\.self)", extra: "let maximumRows = \(maximumLazyRows)")))
        guard case .trapped(let trap) = session.outcome else {
            Issue.record("expected a trap, got \(session.outcome)")
            return
        }
        #expect(trap.cause == .tooManyLazyRows)
        #expect(trap.line == 15)
        _ = session.close()
    }

    @Test func aRangeAtTheRowCapRenders() throws {
        let session = onDemandSession(try compiled(rowsProgram("ForEach(0..<maximumRows, id: \\.self)", extra: "let maximumRows = \(maximumLazyRows)")))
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

    private func build(_ session: ProgramSession, site: Int, index: Int, key: LazyRowKey? = nil, holder: LazyRowHolder = LazyRowHolder()) -> (generation: Int, outcome: LazyRowOutcome) {
        let rowKey = key ?? .number(index)
        let generation = session.leaseLazyRow(site: site, key: rowKey, index: index, holder: holder)
        return (generation, session.buildLazyRow(LazyRowRequest(site: site, index: index, key: rowKey, generation: generation)))
    }

    private func stepsOnlySession(_ program: CompiledProgram) -> ProgramSession {
        let session = onDemandSession(program)
        session.lazyRowTurnLimits = .stepsOnly
        return session
    }

    private func press(_ session: ProgramSession) async {
        guard case .rendered(let tree) = session.outcome, let action = firstAction(in: tree) else {
            Issue.record("no button")
            return
        }
        _ = await session.handle([.action(action)])
    }

    @Test func aRowIsBuiltOnDemandAndJoinsTheTreeOnceLeased() async throws {
        let row = "HStack { Text(verbatim: \"Row \\(number)\"); Toggle(\"On\", isOn: .constant(false)) }"
        let session = stepsOnlySession(try compiled(rowsProgram("ForEach(0..<5000, id: \\.self)", row: row)))
        let (site, first) = try #require(lazySite(session))
        #expect(first.views(5).isEmpty)
        let holder = LazyRowHolder()
        let (generation, outcome) = build(session, site: site, index: 42, holder: holder)
        guard case .built(let built) = outcome else {
            Issue.record("expected a row, got \(outcome)")
            return
        }
        #expect(texts(in: built).contains("Row 42"))
        #expect(built.int(4) == generation)
        await press(session)
        let (_, refreshed) = try #require(lazySite(session))
        #expect(refreshed.views(5).count == 1)
        #expect(refreshed.views(5).first.map { texts(in: $0) }?.contains("Row 42") == true)
        session.releaseLazyRow(site: site, key: .number(42), generation: generation, holder: holder)
        await press(session)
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
        let session = stepsOnlySession(try compiled(rowsProgram("ForEach(0..<5000, id: \\.self)", row: "CountingRow(number: number)", extra: extra)))
        let (site, _) = try #require(lazySite(session))
        let first = LazyRowHolder()
        let second = LazyRowHolder()
        let (generation, outcome) = build(session, site: site, index: 7, holder: first)
        guard case .built(let row) = outcome, let tap = firstAction(in: row) else {
            Issue.record("expected a row with a button, got \(outcome)")
            return
        }
        _ = await session.handle([.action(tap)])
        let (_, afterTap) = try #require(lazySite(session))
        #expect(afterTap.views(5).first.map { texts(in: $0) }?.contains("Row 7 taps 1") == true)
        #expect(session.leaseLazyRow(site: site, key: .number(7), index: 7, holder: second) == generation)
        first.markGone()
        session.releaseLazyRow(site: site, key: .number(7), generation: generation, holder: first)
        guard case .built(let kept) = session.buildLazyRow(LazyRowRequest(site: site, index: 7, key: .number(7), generation: generation)) else {
            Issue.record("the row should still be leased by its second holder")
            return
        }
        #expect(texts(in: kept).contains("Row 7 taps 1"))
        second.markGone()
        let recreated = session.leaseLazyRow(site: site, key: .number(7), index: 7, holder: LazyRowHolder())
        #expect(recreated != generation)
        session.releaseLazyRow(site: site, key: .number(7), generation: generation, holder: second)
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
        let session = stepsOnlySession(try compiled(source))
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
        let session = stepsOnlySession(try compiled(rowsProgram("ForEach(0..<5000, id: \\.self)")))
        let (site, _) = try #require(lazySite(session))
        _ = session.close()
        let (_, outcome) = build(session, site: site, index: 1)
        guard case .unavailable = outcome else {
            Issue.record("expected unavailable, got \(outcome)")
            return
        }
        session.releaseLazyRow(site: site, key: .number(1), generation: 1, holder: LazyRowHolder())
    }

    @Test func aStaleRequestFromAnotherProgramIsRefused() async throws {
        let old = stepsOnlySession(try compiled(rowsProgram("ForEach(0..<5000, id: \\.self)")))
        let replacement = stepsOnlySession(try compiled(rowsProgram("ForEach(0..<10, id: \\.self)")))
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
        let session = stepsOnlySession(try compiled(rowsProgram("ForEach(0..<5000, id: \\.self)", row: row)))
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

    @Test func aRowPastTheWholeTurnBudgetIsBuiltByABatchInsteadOfStopping() async throws {
        let extra = """
        func slowLabel(_ number: Int) -> String {
            var sum = 0
            for index in 0..<(number == 9 ? 50_000 : 10) {
                sum = (sum + index) % 7
            }
            return "Row \\(number) \\(sum)"
        }
        """
        let session = stepsOnlySession(try compiled(rowsProgram("ForEach(0..<5000, id: \\.self)", row: "Text(verbatim: slowLabel(number))", extra: extra)))
        let (site, _) = try #require(lazySite(session))
        session.finishLazyRowTurn()
        let holder = LazyRowHolder()
        let (generation, first) = build(session, site: site, index: 9, holder: holder)
        guard case .waitingForABatch = first else {
            Issue.record("a row past the whole turn's budget should wait for a batch, got \(first)")
            return
        }
        #expect(session.failure == nil)
        session.finishLazyRowTurn()
        let request = LazyRowRequest(site: site, index: 9, key: .number(9), generation: generation)
        guard case .waitingForABatch = session.buildLazyRow(request) else {
            Issue.record("a row that needed a batch should not be tried on demand again")
            return
        }
        #expect(session.takeLazyRowStatistics().longestRowSteps <= maximumLazyRowSteps)
        let (_, before) = try #require(lazySite(session))
        _ = await session.handle([.renderLazyRows])
        let (_, after) = try #require(lazySite(session))
        #expect(after == before, "the batch should build the waiting row without rendering the tree")
        let builds = session.lazyRowBuilds
        guard case .built(let row) = session.buildLazyRow(request) else {
            Issue.record("the row built by the batch should be handed out")
            return
        }
        #expect(texts(in: row).contains { $0.hasPrefix("Row 9 ") })
        #expect(session.lazyRowBuilds == builds, "handing out the row built by the batch ran it again")
        #expect(session.failure == nil)
        _ = session.close()
    }

    private let heavyRowLabel = """
    func heavyLabel(_ number: Int) -> String {
        var sum = 0
        for index in 0..<20_000 {
            sum = (sum + index) % 7
        }
        return "Row \\(number) \\(sum)"
    }
    """

    @Test func theFirstRowOfASiteWithNoSizeRunsPastTheRowBudgetOncePerTurn() async throws {
        let session = stepsOnlySession(try compiled(rowsProgram("ForEach(0..<5000, id: \\.self)", row: "Text(verbatim: heavyLabel(number))", extra: heavyRowLabel)))
        let (site, _) = try #require(lazySite(session))
        session.finishLazyRowTurn()
        func sizing(_ index: Int) -> LazyRowOutcome {
            let generation = session.leaseLazyRow(site: site, key: .number(index), index: index)
            return session.buildLazyRow(LazyRowRequest(site: site, index: index, key: .number(index), generation: generation, sizesItsSite: true))
        }
        guard case .built(let row) = sizing(0) else {
            Issue.record("the row that sizes its site should run past the row budget")
            return
        }
        #expect(texts(in: row).contains("Row 0 0"))
        guard case .deferredToTheNextTurn = sizing(1) else {
            Issue.record("only one row a turn sizes its site")
            return
        }
        session.finishLazyRowTurn()
        guard case .waitingForABatch = build(session, site: site, index: 2).outcome else {
            Issue.record("a row that does not size its site keeps the row budget")
            return
        }
        #expect(session.failure == nil)
        _ = session.close()
    }

    @Test func theBatchForAWaitingRowAlsoBuildsTheRowsDeferredBesideIt() async throws {
        let session = stepsOnlySession(try compiled(rowsProgram("ForEach(0..<5000, id: \\.self)", row: "Text(verbatim: heavyLabel(number))", extra: heavyRowLabel)))
        let (site, _) = try #require(lazySite(session))
        session.finishLazyRowTurn()
        let (waitingGeneration, waiting) = build(session, site: site, index: 0)
        let (deferredGeneration, deferred) = build(session, site: site, index: 1)
        guard case .waitingForABatch = waiting, case .deferredToTheNextTurn = deferred else {
            Issue.record("expected a waiting and a deferred row, got \(waiting) and \(deferred)")
            return
        }
        _ = await session.handle([.renderLazyRows])
        #expect(session.lazyRowBuilds == 2)
        session.finishLazyRowTurn()
        for (index, generation) in [(0, waitingGeneration), (1, deferredGeneration)] {
            guard case .built(let row) = session.buildLazyRow(LazyRowRequest(site: site, index: index, key: .number(index), generation: generation)) else {
                Issue.record("row \(index) should have been built by the batch")
                return
            }
            #expect(texts(in: row).contains("Row \(index) 0"))
        }
        #expect(session.lazyRowBuilds == 2)
        _ = session.close()
    }

    @Test func rowsPastTheTurnBudgetWaitForTheNextTurn() async throws {
        let extra = """
        func busyLabel(_ number: Int) -> String {
            var sum = 0
            for index in 0..<6_000 {
                sum = (sum + index) % 7
            }
            return "Row \\(number) \\(sum)"
        }
        """
        let session = stepsOnlySession(try compiled(rowsProgram("ForEach(0..<5000, id: \\.self)", row: "Text(busyLabel(number))", extra: extra)))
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
        #expect(built == 2)
        let first = try #require(deferred)
        #expect(first == 2)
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
        let session = stepsOnlySession(try compiled(rowsProgram("ForEach(0..<5000, id: \\.self)", row: row)))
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

    @Test func releasedRowsNoLongerCountTowardTheNodeLimit() async throws {
        let row = "VStack { " + (0..<60).map { "Text(\"\\(number) \($0)\")" }.joined(separator: "; ") + " }"
        let session = stepsOnlySession(try compiled(rowsProgram("ForEach(0..<5000, id: \\.self)", row: row)))
        let (site, _) = try #require(lazySite(session))
        for round in 0..<6 {
            var leases: [(Int, Int, LazyRowHolder)] = []
            for index in (round * 100)..<(round * 100 + 100) {
                let holder = LazyRowHolder()
                let (generation, outcome) = build(session, site: site, index: index, holder: holder)
                guard case .built = outcome else {
                    Issue.record("row \(index) did not build: \(String(describing: session.failure))")
                    return
                }
                leases.append((index, generation, holder))
            }
            for (index, generation, holder) in leases {
                holder.markGone()
                session.releaseLazyRow(site: site, key: .number(index), generation: generation, holder: holder)
            }
            session.finishLazyRowTurn()
        }
        #expect(session.failure == nil)
        #expect(session.leasedLazyRowCount == 0)
        #expect(session.machine.lazyRowNodesBuiltOnDemand == 0)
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
        let session = stepsOnlySession(try compiled(rowsProgram("ForEach(items)", row: "StatefulRow(item: number)", extra: extra)))
        let (site, _) = try #require(lazySite(session))
        let baseline = session.machine.heapStatistics.liveObjects
        for round in 0..<20 {
            var leases: [(Int, Int, LazyRowHolder)] = []
            for index in 0..<300 where index % 20 == round {
                let holder = LazyRowHolder()
                let (generation, outcome) = build(session, site: site, index: index, key: .number(index), holder: holder)
                guard case .built(let row) = outcome else {
                    Issue.record("row \(index) did not build")
                    return
                }
                if let binding = firstBoolBinding(in: row) {
                    _ = await session.handle([.write(binding, .bool(true))])
                }
                leases.append((index, generation, holder))
            }
            for (index, generation, holder) in leases {
                holder.markGone()
                session.releaseLazyRow(site: site, key: .number(index), generation: generation, holder: holder)
            }
            session.finishLazyRowTurn()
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
        let session = stepsOnlySession(try compiled(source))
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

    @Test func duplicateKeysBuildEveryRowWithGenerationZero() async throws {
        let source = """
        import SwiftUI

        struct ContentView: View {
            private let names = ["a", "b", "a"] + (0..<300).map { "n\\($0)" }

            var body: some View {
                ScrollView {
                    LazyVStack {
                        ForEach(names, id: \\.self) { name in
                            Text(name)
                        }
                    }
                }
            }
        }
        """
        let session = stepsOnlySession(try compiled(source))
        let (site, node) = try #require(lazySite(session))
        #expect(node.views(5).count == 303)
        #expect(node.views(5).allSatisfy { $0.int(4) == 0 })
        let (_, outcome) = build(session, site: site, index: 4, key: .text("n1"))
        guard case .built = outcome else {
            Issue.record("a row of a ForEach with duplicate ids should still build, got \(outcome)")
            return
        }
        _ = session.close()
    }

    @Test func noRowStartsOnceTheTurnHasSpentItsBuildTime() async throws {
        let session = stepsOnlySession(try compiled(rowsProgram("ForEach(0..<5000, id: \\.self)")))
        session.lazyRowTurnLimits = LazyRowTurnLimits(steps: maximumLazyRowStepsPerTurn, buildTime: .zero)
        let (site, _) = try #require(lazySite(session))
        session.finishLazyRowTurn()
        guard case .built = build(session, site: site, index: 0).outcome else {
            Issue.record("the first row of a turn always builds")
            return
        }
        guard case .deferredToTheNextTurn = build(session, site: site, index: 1).outcome else {
            Issue.record("a second row should wait once the turn spent its build time")
            return
        }
        session.finishLazyRowTurn()
        guard case .built = build(session, site: site, index: 1).outcome else {
            Issue.record("the deferred row should build on the next turn")
            return
        }
        _ = session.close()
    }

    @Test func aRowThatRunsOutOfTheTurnsRemainderIsDeferredNotStopped() async throws {
        let extra = """
        func busyLabel(_ number: Int) -> String {
            var sum = 0
            for index in 0..<10_000 {
                sum = (sum + index) % 7
            }
            return "Row \\(number) \\(sum)"
        }
        """
        let session = stepsOnlySession(try compiled(rowsProgram("ForEach(0..<5000, id: \\.self)", row: "Text(busyLabel(number))", extra: extra)))
        let (site, _) = try #require(lazySite(session))
        session.finishLazyRowTurn()
        guard case .built = build(session, site: site, index: 0).outcome else {
            Issue.record("the first row should build with the whole turn")
            return
        }
        let holder = LazyRowHolder()
        let (generation, second) = build(session, site: site, index: 1, holder: holder)
        guard case .deferredToTheNextTurn = second else {
            Issue.record("the second row ran out of the turn's remainder and should wait, got \(second)")
            return
        }
        #expect(session.failure == nil)
        session.finishLazyRowTurn()
        guard case .built(let row) = session.buildLazyRow(LazyRowRequest(site: site, index: 1, key: .number(1), generation: generation)) else {
            Issue.record("the deferred row should build on the next turn")
            return
        }
        #expect(texts(in: row).contains { $0.hasPrefix("Row 1 ") })
        _ = session.close()
    }

    @Test func aRowCapturingAMutableVarOfTheBodyStaysEager() async throws {
        let source = """
        import SwiftUI

        struct ContentView: View {
            var body: some View {
                var offset = 0
                [3, 4, 5].forEach { offset += $0 }
                return ScrollView {
                    LazyVStack {
                        ForEach(0..<3000, id: \\.self) { number in
                            Text(verbatim: "Row \\(number) offset \\(offset)")
                        }
                    }
                }
            }
        }
        """
        let session = stepsOnlySession(try compiled(source))
        guard case .rendered(let root) = session.outcome else {
            Issue.record("did not render: \(session.outcome)")
            return
        }
        #expect(lazyNodes(in: root).isEmpty)
        #expect(eagerRowCount(in: root) == 3000)
        _ = session.close()
    }

    @Test(arguments: [(2, false), (3, true)])
    func aRowBuiltOnDemandCountsTheCostlyContainersAboveItsSite(formsInTheRow: Int, stops: Bool) async throws {
        let outer = maximumCostlyContainerNesting - 2
        let row = String(repeating: "Form { ", count: formsInTheRow) + "Text(verbatim: \"Row \\(number)\")" + String(repeating: " }", count: formsInTheRow)
        let content = "ScrollView { LazyVStack { ForEach(0..<5000, id: \\.self) { number in \(row) } } }"
        let source = """
        import SwiftUI

        struct ContentView: View {
            var body: some View {
                \(String(repeating: "Form { ", count: outer))\(content)\(String(repeating: " }", count: outer))
            }
        }
        """
        let session = stepsOnlySession(try compiled(source))
        let (site, _) = try #require(lazySite(session))
        let outcome = build(session, site: site, index: 7).outcome
        if stops {
            guard case .unavailable = outcome else {
                Issue.record("a row past the costly container limit should stop the program, got \(outcome)")
                return
            }
            #expect(session.failure?.reason == .containersNestedTooDeeply)
        } else {
            guard case .built = outcome else {
                Issue.record("a row within the costly container limit should build, got \(outcome)")
                return
            }
            #expect(session.failure == nil)
        }
        _ = session.close()
    }

    @Test(arguments: [10_000, 20_000])
    func partlyBuiltRowsLeaveNoStateBehindWhileScrolling(busySteps: Int) async throws {
        let extra = """
        struct Holder: View {
            let number: Int
            @State private var count = 0
            var body: some View {
                Text(verbatim: "Holder \\(number) \\(count)")
            }
        }

        struct Busy: View {
            let number: Int
            var body: some View {
                Text(verbatim: busyLabel(number))
            }
        }

        func busyLabel(_ number: Int) -> String {
            var sum = 0
            for index in 0..<\(busySteps) {
                sum = (sum + index) % 7
            }
            return "Row \\(number) \\(sum)"
        }
        """
        let row = "VStack { Holder(number: number); Busy(number: number) }"
        let session = stepsOnlySession(try compiled(rowsProgram("ForEach(0..<5000, id: \\.self)", row: row, extra: extra)))
        let (site, _) = try #require(lazySite(session))
        session.finishLazyRowTurn()
        let baseline = session.machine.heapStatistics.liveObjects
        var partlyBuilt = 0
        for round in 0..<150 {
            var leases: [(Int, Int, LazyRowHolder)] = []
            for index in [round * 2, round * 2 + 1] {
                let holder = LazyRowHolder()
                let (generation, outcome) = build(session, site: site, index: index, holder: holder)
                switch outcome {
                case .deferredToTheNextTurn, .waitingForABatch: partlyBuilt += 1
                default: break
                }
                leases.append((index, generation, holder))
            }
            for (index, generation, holder) in leases {
                holder.markGone()
                session.releaseLazyRow(site: site, key: .number(index), generation: generation, holder: holder)
            }
            session.finishLazyRowTurn()
        }
        #expect(partlyBuilt >= 150)
        #expect(session.failure == nil)
        #expect(session.machine.heapStatistics.liveObjects < baseline + 50, "\(session.machine.heapStatistics.liveObjects - baseline) objects stayed")
        #expect(await session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func aLeaseTakenDuringAParkedBatchLeavesTheRowsActionToTheBatch() async throws {
        let source = """
        import SwiftUI

        func slowTotal(_ taps: Int) -> Int {
            var sum = 0
            for index in 0..<(taps == 0 ? 10 : 2_000_000) {
                sum = (sum + index) % 1_000_003
            }
            return sum
        }

        struct Row: View {
            let number: Int
            @State private var isOn = false
            var body: some View {
                HStack {
                    Toggle("Row \\(number)", isOn: $isOn)
                    Button("Flip \\(number)") { print("flip", number) }
                }
            }
        }

        struct ContentView: View {
            @State private var taps = 0

            var body: some View {
                VStack {
                    Button("Tap \\(taps)") { taps += slowTotal(1) }
                    ScrollView {
                        LazyVStack {
                            ForEach(0..<5000, id: \\.self) { number in
                                Row(number: number)
                            }
                        }
                    }
                }
            }
        }
        """
        let session = stepsOnlySession(try compiled(source))
        let (site, _) = try #require(lazySite(session))
        guard case .rendered(let tree) = session.outcome, let tap = firstAction(in: tree) else {
            Issue.record("no button")
            return
        }
        let first = LazyRowHolder()
        guard case .built(let built) = build(session, site: site, index: 7, holder: first).outcome, let flip = firstAction(in: built) else {
            Issue.record("row 7 should build with its button")
            return
        }
        let batch = Task { await session.handle([.action(tap), .action(flip)], slice: .milliseconds(1)) }
        while !session.isHandling {
            await Task.yield()
        }
        first.markGone()
        let second = LazyRowHolder()
        let renewed = session.leaseLazyRow(site: site, key: .number(7), index: 7, holder: second)
        _ = await batch.value
        #expect(session.failure == nil)
        #expect(session.takeOutput() == "flip 7\n", "the press queued behind the parked action lost the row's action")
        second.markGone()
        session.releaseLazyRow(site: site, key: .number(7), generation: renewed, holder: second)
        #expect(await session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }
    private let slowToggleRow = """
    func slowLabel(_ number: Int) -> String {
        var sum = 0
        for index in 0..<1_000_000 {
            sum = (sum + index) % 7
        }
        return "Row \\(number) \\(sum)"
    }

    struct SlowRow: View {
        let number: Int
        @State private var isOn = false
        var body: some View {
            Toggle(slowLabel(number) + " \\(isOn)", isOn: $isOn)
        }
    }
    """

    private func waitUntilTheBatchIsBuildingARow(_ session: ProgramSession) async -> Bool {
        while !session.isHandlingABatch {
            await Task.yield()
        }
        while session.lazyRowBuildingInABatch == nil && session.isHandlingABatch {
            await Task.yield()
        }
        return session.lazyRowBuildingInABatch != nil
    }

    @Test func aRowTheBatchBuiltForAReleasedLeaseIsNotHandedToTheNextLease() async throws {
        let session = stepsOnlySession(try compiled(rowsProgram("ForEach(0..<5000, id: \\.self)", row: "SlowRow(number: number)", extra: slowToggleRow)))
        let (site, _) = try #require(lazySite(session))
        session.finishLazyRowTurn()
        let first = LazyRowHolder()
        let (oldGeneration, outcome) = build(session, site: site, index: 7, holder: first)
        guard case .waitingForABatch = outcome else {
            Issue.record("the slow row should wait for a batch, got \(outcome)")
            return
        }
        let batch = Task { await session.handle([.renderLazyRows], slice: .milliseconds(1)) }
        guard await waitUntilTheBatchIsBuildingARow(session) else {
            Issue.record("the batch built the row without resting; make the row slower")
            return
        }
        first.markGone()
        session.releaseLazyRow(site: site, key: .number(7), generation: oldGeneration, holder: first)
        let second = LazyRowHolder()
        let newGeneration = session.leaseLazyRow(site: site, key: .number(7), index: 7, holder: second)
        let request = LazyRowRequest(site: site, index: 7, key: .number(7), generation: newGeneration)
        guard case .deferredUntilTheBatchEnds = session.buildLazyRow(request) else {
            Issue.record("a request during the batch should wait for it to end")
            return
        }
        _ = await batch.value
        session.finishLazyRowTurn()
        if case .built(let handed) = session.buildLazyRow(request) {
            #expect(handed.int(4) == newGeneration, "the row built for the released lease was handed to the new one")
        }
        _ = await session.handle([.renderLazyRows])
        session.finishLazyRowTurn()
        guard case .built(let row) = session.buildLazyRow(request), let binding = firstBoolBinding(in: row) else {
            Issue.record("the new lease's row should be built by the second batch")
            return
        }
        #expect(row.int(4) == newGeneration)
        _ = await session.handle([.write(binding, .bool(true))])
        await press(session)
        let (_, after) = try #require(lazySite(session))
        let rowSeven = after.views(5).first { $0.int(3) == 7 }
        #expect(rowSeven.map { texts(in: $0).contains { $0.hasPrefix("Row 7 ") && $0.hasSuffix(" true") } } == true, "the toggle flipped on the handed row was lost")
        _ = session.close()
    }

    @Test func aWaitingRowWhoseHolderLeftDuringTheBatchIsNotBuilt() async throws {
        let session = stepsOnlySession(try compiled(rowsProgram("ForEach(0..<5000, id: \\.self)", row: "SlowRow(number: number)", extra: slowToggleRow)))
        let (site, _) = try #require(lazySite(session))
        session.finishLazyRowTurn()
        let (_, first) = build(session, site: site, index: 0)
        session.finishLazyRowTurn()
        let leaving = LazyRowHolder()
        let (_, second) = build(session, site: site, index: 1, holder: leaving)
        guard case .waitingForABatch = first, case .waitingForABatch = second else {
            Issue.record("both slow rows should wait for a batch, got \(first) and \(second)")
            return
        }
        let builds = session.lazyRowBuilds
        let batch = Task { await session.handle([.renderLazyRows], slice: .milliseconds(1)) }
        guard await waitUntilTheBatchIsBuildingARow(session) else {
            Issue.record("the batch built the row without resting; make the row slower")
            return
        }
        #expect(session.lazyRowBuildingInABatch?.index == 0)
        leaving.markGone()
        _ = await batch.value
        #expect(session.lazyRowBuilds == builds + 1, "the batch built a row whose holder had left")
        _ = session.close()
    }

    @Test func rowsReleasedDuringAWaitingRowsBatchAreFreed() async throws {
        let session = stepsOnlySession(try compiled(rowsProgram("ForEach(0..<5000, id: \\.self)", row: "SlowRow(number: number)", extra: slowToggleRow)))
        let (site, _) = try #require(lazySite(session))
        var previous: (index: Int, generation: Int, holder: LazyRowHolder)?
        var baseline: Int?
        for round in 0..<24 {
            session.finishLazyRowTurn()
            let holder = LazyRowHolder()
            let (generation, outcome) = build(session, site: site, index: round, holder: holder)
            guard case .waitingForABatch = outcome else {
                Issue.record("row \(round) should wait for a batch, got \(outcome)")
                return
            }
            let batch = Task { await session.handle([.renderLazyRows], slice: .milliseconds(1)) }
            guard await waitUntilTheBatchIsBuildingARow(session) else {
                Issue.record("the batch built row \(round) without resting; make the row slower")
                return
            }
            if let previous {
                previous.holder.markGone()
                session.releaseLazyRow(site: site, key: .number(previous.index), generation: previous.generation, holder: previous.holder)
            }
            _ = await batch.value
            guard case .built = session.buildLazyRow(LazyRowRequest(site: site, index: round, key: .number(round), generation: generation)) else {
                Issue.record("row \(round) should have been built by the batch")
                return
            }
            previous = (round, generation, holder)
            if round == 3 {
                baseline = session.machine.heapStatistics.liveObjects
            }
        }
        let kept = try #require(baseline)
        #expect(session.machine.heapStatistics.liveObjects <= kept + 5, "\(session.machine.heapStatistics.liveObjects - kept) objects stayed")
        #expect(await session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func theFirstRowOfATurnThatRunsPastTheTurnsBuildTimeWaitsForABatch() async throws {
        let extra = """
        func busyLabel(_ number: Int) -> String {
            var sum = 0
            for index in 0..<5_000 {
                sum = (sum + index) % 7
            }
            return "Row \\(number) \\(sum)"
        }
        """
        let session = onDemandSession(try compiled(rowsProgram("ForEach(0..<5000, id: \\.self)", row: "Text(busyLabel(number))", extra: extra)))
        session.lazyRowTurnLimits = LazyRowTurnLimits(steps: maximumLazyRowStepsPerTurn, buildTime: .zero)
        let (site, _) = try #require(lazySite(session))
        session.finishLazyRowTurn()
        let (generation, outcome) = build(session, site: site, index: 0)
        guard case .waitingForABatch = outcome else {
            Issue.record("a first row that runs past the turn's build time should wait for a batch, got \(outcome)")
            return
        }
        #expect(session.failure == nil)
        _ = await session.handle([.renderLazyRows])
        session.finishLazyRowTurn()
        guard case .built(let row) = session.buildLazyRow(LazyRowRequest(site: site, index: 0, key: .number(0), generation: generation)) else {
            Issue.record("the batch should build the row")
            return
        }
        #expect(texts(in: row).contains { $0.hasPrefix("Row 0 ") })
        _ = session.close()
    }

    @Test func splicingPrefersTheRowBuiltSinceTheRenderOverTheTreesOlderOne() async throws {
        let row = "HStack { Text(verbatim: \"Row \\(number)\"); Toggle(\"On\", isOn: .constant(false)) }"
        let session = stepsOnlySession(try compiled(rowsProgram("ForEach(0..<5000, id: \\.self)", row: row)))
        let (site, _) = try #require(lazySite(session))
        let first = LazyRowHolder()
        let (oldGeneration, outcome) = build(session, site: site, index: 7, holder: first)
        guard case .built = outcome else {
            Issue.record("row 7 should build, got \(outcome)")
            return
        }
        await press(session)
        first.markGone()
        session.releaseLazyRow(site: site, key: .number(7), generation: oldGeneration, holder: first)
        let (newGeneration, again) = build(session, site: site, index: 7)
        guard case .built = again, case .rendered(let tree) = session.outcome else {
            Issue.record("row 7 should build again, got \(again)")
            return
        }
        #expect(newGeneration != oldGeneration)
        let spliced = try #require(lazyNodes(in: session.splicingLazyRows(into: tree)).first)
        #expect(spliced.views(5).filter { $0.int(3) == 7 }.map { $0.int(4) } == [newGeneration])
        _ = session.close()
    }
}
}
