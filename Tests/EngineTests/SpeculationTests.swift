import Engine
import EngineDiagnostics
import EngineIR
import EngineParse
@testable import EngineResolve
import SwiftSyntax
import Testing

private func nestedSource(declarations: String, body: String) -> String {
    "import SwiftUI\n\(declarations)\nstruct ContentView: View {\n    var body: some View {\n        \(body)\n    }\n}\n"
}

private let wrapDeclaration = """
struct Wrap<Item, Row: View>: View {
    let item: Item
    @ViewBuilder let row: (Item) -> Row
    var body: some View { row(item) }
}
"""

private func nestedMixedViewArguments(_ depth: Int) -> String {
    var argument = "1"
    for _ in 0..<depth {
        argument = "Wrap(item: \(argument)) { Text(\"\\($0)\") }.item"
    }
    return nestedSource(declarations: wrapDeclaration, body: "Wrap(item: \(argument)) { Text(\"\\($0)\") }")
}

private func nestedGenericFunctionArguments(_ depth: Int) -> String {
    let argument = (0..<depth).reduce("1") { inner, _ in "identity(\(inner))" }
    return nestedSource(declarations: "func identity<T>(_ value: T) -> T { value }\n\(wrapDeclaration)", body: "Wrap(item: \(argument)) { Text(\"\\($0)\") }")
}

private func nestedErasedViews(_ depth: Int) -> String {
    let declaration = "struct Card<Content: View>: View {\n    let title: String\n    @ViewBuilder let content: () -> Content\n    var body: some View { content() }\n}\nfunc named(_ text: String) -> String { text }"
    let title = (0..<depth).reduce("\"x\"") { inner, _ in "named(\(inner))" }
    let body = (0..<depth).reduce("Text(\"x\")") { inner, _ in "Card(title: \(title)) { \(inner) }" }
    return nestedSource(declarations: declaration, body: body)
}

private func nestedMixedViews(_ depth: Int) -> String {
    let declaration = "struct Leaf: Identifiable { let id: Int }\nstruct CardList<Item: Identifiable, Row: View>: View {\n    let items: [Item]\n    @ViewBuilder let row: (Item) -> Row\n    var body: some View { VStack { ForEach(items) { item in row(item) } } }\n}"
    let body = (0..<depth).reduce("Text(\"deep\")") { inner, _ in "CardList(items: [Leaf(id: 1)]) { _ in \(inner) }" }
    return nestedSource(declarations: declaration, body: body)
}

private func nestedOverloadedClosures(_ depth: Int) -> String {
    let declaration = "func apply(_ change: (Int) -> Int) -> Int { change(1) }\nfunc apply(_ change: (String) -> String) -> String { change(\"a\") }"
    let inner = (0..<depth).reduce("1") { inner, _ in "apply { _ in \(inner) }" }
    return nestedSource(declarations: declaration, body: "Text(\"\\(\(inner))\")")
}

private func nestedTrailingClosureChains(_ depth: Int) -> String {
    let chain = (0..<depth).reduce("[1, 2, 3]") { inner, _ in "\(inner).map { $0 + 1 }" }
    return nestedSource(declarations: "", body: "Text(\"\\(\(chain).count)\")")
}

private func compileTime(_ source: String) -> (Duration, CompileResult) {
    let (result, cpuTime) = compileCPUTime(source)
    return (cpuTime, result)
}

@Test(arguments: [
    ("mixed generic view arguments", nestedMixedViewArguments),
    ("generic function arguments", nestedGenericFunctionArguments),
    ("erased generic views", nestedErasedViews),
    ("mixed generic views", nestedMixedViews),
    ("trailing closure chains", nestedTrailingClosureChains),
] as [(String, @Sendable (Int) -> String)])
func nestingTwentyDeepCompilesInTimeNearLinearInDepth(_ shape: String, _ source: @Sendable (Int) -> String) {
    let (shallow, _) = compileTime(source(10))
    let (deep, result) = compileTime(source(20))
    #expect(deep < .seconds(2), "\(shape) 20 deep took \(deep)")
    #expect(deep < shallow * 6 + .milliseconds(200), "\(shape): 10 deep took \(shallow), 20 deep took \(deep)")
    guard case .compiled = result else {
        Issue.record("\(shape) 20 deep was rejected")
        return
    }
}

@Test func closuresInOverloadedCallsStopWithADiagnosticPastSevenDeep() {
    guard case .compiled = compileProgram(source: nestedOverloadedClosures(7)) else {
        Issue.record("closures in overloaded calls 7 deep were rejected")
        return
    }
    for depth in [8, 20] {
        let (time, result) = compileTime(nestedOverloadedClosures(depth))
        #expect(time < .seconds(2), "closures in overloaded calls \(depth) deep took \(time)")
        guard case .rejected(let diagnostics) = result else {
            Issue.record("closures in overloaded calls \(depth) deep compiled")
            continue
        }
        #expect(diagnostics.map(\.code) == [.ambiguous], "\(diagnostics)")
    }
}

@Test func mixedGenericViewArgumentsNestedTwentyDeepCompile() {
    guard case .compiled = compileProgram(source: nestedMixedViewArguments(20)) else {
        Issue.record("mixed generic view arguments nested 20 deep were rejected")
        return
    }
}

private let probedCardList = """
import SwiftUI
struct Fruit: Identifiable, Hashable, Decodable { let id: Int; let name: String }
struct Tag<Value: Hashable>: Hashable { let value: Value }
struct Page<Value: Decodable>: Decodable { let value: Value }
struct CardList<Item: Identifiable, Row: View>: View {
    let items: [Item]
    @ViewBuilder let row: (Item) -> Row
    func tapped(_ item: Item) { print("tap") }
    init(items: [Item], @ViewBuilder row: @escaping (Item) -> Row) {
        self.items = items
        self.row = row
    }
    var body: some View { VStack { ForEach(items) { item in Button { tapped(item) } label: { row(item) } } } }
}
func identity<T>(_ value: T) -> T { value }
struct Keyed<Item: Hashable, Row: View>: View {
    let tag: Tag<Item>
    let row: (Item) -> Row
    init(item: Item, @ViewBuilder row: @escaping (Item) -> Row) {
        self.tag = Tag(value: item)
        self.row = row
    }
    var body: some View { row(tag.value) }
}
struct Loaded<Item: Decodable, Row: View>: View {
    let page: Page<Item>?
    let row: (Item) -> Row
    init(item: Item, @ViewBuilder row: @escaping (Item) -> Row) {
        self.page = nil
        self.row = row
    }
    var body: some View { Text("\\(page == nil)") }
}
let probe = CardList(items: identity([Fruit(id: 1, name: "Fig")])) { Text($0.name) }
let keyed = Keyed(item: Fruit(id: 2, name: "Kiwi")) { Text($0.name) }
let loaded = Loaded(item: Fruit(id: 3, name: "Lime")) { Text($0.name) }
"""

private struct ResolverState: Equatable {
    let functions: [ObjectIdentifier]
    let deferredBodies: Int
    let deferredChecks: Int
    let diagnostics: Int
    let silentAborts: Int
    let lateViewSpecializations: Int
    let specializationKeys: Set<String>
    let structNames: Set<String>
    let signatures: Set<String>
    let identitySpecializations: Set<String>
    let pendingFieldDefaults: Int
    let pendingParameterDefaults: Int
    let lateFieldDefaults: Int
    let structs: [ObjectIdentifier]
    let enums: [ObjectIdentifier]
    let memberTables: Set<ObjectIdentifier>
    let equatableDeclarations: Set<ObjectIdentifier>
    let decodableStructs: Int
    let decodableEnums: Int
    let genericFunctionSpecializations: Int
    let placeholderFunctionSpecializations: Int
    let specializationLimitReached: Bool
    let mainCaptures: [ObjectIdentifier]

    init(_ resolver: Resolver) {
        functions = resolver.allFunctions.map(ObjectIdentifier.init)
        deferredBodies = resolver.deferredBodies.count
        deferredChecks = resolver.deferredChecks.count
        diagnostics = resolver.diagnostics.count
        silentAborts = resolver.silentAbortPositions.count
        lateViewSpecializations = resolver.lateViewSpecializations.count
        specializationKeys = Set(resolver.specializationsByKey.keys)
        structNames = Set(resolver.structs.keys)
        signatures = resolver.signatures.elements
        identitySpecializations = Set(resolver.genericGlobalFunctions["identity"]?.specializations.keys ?? [:].keys)
        pendingFieldDefaults = resolver.pendingFieldDefaults.count
        pendingParameterDefaults = resolver.pendingParameterDefaults.count
        lateFieldDefaults = resolver.lateFieldDefaults.count
        let madeByChecks = resolver.erasedThunks.union(resolver.archetypes)
        structs = resolver.allStructs.map(ObjectIdentifier.init).filter { !madeByChecks.contains($0) }
        enums = resolver.allEnums.map(ObjectIdentifier.init)
        memberTables = Set(resolver.members.keys).subtracting(madeByChecks)
        equatableDeclarations = Set(resolver.equatableDeclarations.keys)
        decodableStructs = resolver.decodableStructDeclarations.count
        decodableEnums = resolver.decodableEnumDeclarations.count
        genericFunctionSpecializations = resolver.genericFunctionSpecializationCount
        placeholderFunctionSpecializations = resolver.placeholderFunctionSpecializationCount
        specializationLimitReached = resolver.specializationLimitReached
        mainCaptures = resolver.main.captures.map(ObjectIdentifier.init)
    }
}

@Test func undoingAProbeThatMadeSpecializationsLeavesNoneOfItsDeclarations() throws {
    let parsed = parse(source: probedCardList)
    let resolver = Resolver(parsed: parsed, system: .current)
    resolver.findSwiftUIImports(in: parsed.files)
    resolver.collectDeclarations(parsed.files)
    let bindings = parsed.tree.statements.compactMap { $0.item.as(VariableDeclSyntax.self)?.bindings.first?.initializer?.value }
    #expect(bindings.count == 3)
    let before = ResolverState(resolver)
    let speculation = resolver.beginSpeculation()
    for binding in bindings {
        _ = try resolver.expression(binding)
    }
    let during = ResolverState(resolver)
    #expect(during.lateViewSpecializations > before.lateViewSpecializations)
    #expect(during.specializationKeys.count > before.specializationKeys.count)
    #expect(during.deferredBodies > before.deferredBodies)
    #expect(during.functions.count > before.functions.count)
    #expect(during.identitySpecializations.count > before.identitySpecializations.count)
    #expect(during.signatures.count > before.signatures.count)
    #expect(during.memberTables.count > before.memberTables.count)
    #expect(during.structs.count > before.structs.count)
    #expect(during.equatableDeclarations.count > before.equatableDeclarations.count)
    #expect(during.decodableStructs > before.decodableStructs)
    #expect(during.genericFunctionSpecializations > before.genericFunctionSpecializations)
    resolver.undo(speculation)
    let after = ResolverState(resolver)
    #expect(after == before)
    #expect(after.structs == before.structs)
    #expect(after.memberTables == before.memberTables)
    #expect(after.equatableDeclarations == before.equatableDeclarations)
    #expect(!resolver.specializationsByKey.keys.contains { $0.hasPrefix("CardList<") && $0.contains("Fruit") })
}

@Test func aMixedGenericViewInAFieldDefaultResolvesEachLaterDefaultOnce() throws {
    let source = """
    import SwiftUI
    struct Leaf: Identifiable { let id: Int }
    struct CardList<Item: Identifiable, Row: View>: View {
        let items: [Item]
        @ViewBuilder let row: (Item) -> Row
        var body: some View { VStack { ForEach(items) { item in row(item) } } }
    }
    struct ContentView: View {
        let list = CardList(items: [Leaf(id: 1)]) { Text("\\($0.id)") }
        let doubled = [1, 2].map { value in value * 2 }
        var body: some View { Text("\\(doubled.count)") }
    }
    """
    let parsed = parse(source: source)
    let resolution = resolve(parsed)
    let program = try #require(resolution.program, "\(resolution.diagnostics)")
    let line = 10
    let closures = program.functions.filter { $0.name == "closure" && parsed.map.position(atUTF8Offset: $0.position).line == line }
    #expect(closures.count == 1, "\(closures.count) closures for the default on line \(line)")
}


private func probesAfterClosures(closures: Int, probes: Int) -> String {
    var lines = [
        "func apply(_ change: (Int) -> Int) -> Int { change(1) }",
        "func apply(_ change: (String) -> String) -> String { change(\"a\") }",
    ]
    lines += (0..<closures).map { "let a\($0) = [1].map { $0 + 1 }" }
    lines += (0..<probes).map { "let b\($0) = apply { $0 + 1 }" }
    lines.append("print(a0, b0)")
    return lines.joined(separator: "\n")
}

@Test func overloadProbesCostTheSameAfterManyEarlierClosures() {
    let probes = 2_000
    let measurements = 3
    var few = Duration.seconds(Int64.max)
    var closuresAlone = few
    var many = few
    for _ in 0..<measurements {
        let (fewTime, fewResult) = compileTime(probesAfterClosures(closures: 500, probes: probes))
        let (closuresTime, _) = compileTime(probesAfterClosures(closures: 20_000, probes: 1))
        let (manyTime, manyResult) = compileTime(probesAfterClosures(closures: 20_000, probes: probes))
        guard case .compiled = fewResult, case .compiled = manyResult else {
            Issue.record("the probes were rejected")
            return
        }
        few = min(few, fewTime)
        closuresAlone = min(closuresAlone, closuresTime)
        many = min(many, manyTime)
        if many - closuresAlone < few * 2 + .milliseconds(250) { return }
    }
    Issue.record("\(probes) probes took \(few) after 500 closures and \(many - closuresAlone) after 20,000, at best of \(measurements)")
}

@Test func fiveThousandPlainMixedGenericViewCallsCompile() {
    let helpers = (0..<5_000).map { "    var list\($0): some View { CardList(items: leaves) { Text(\"\\($0.id)\") } }" }.joined(separator: "\n")
    let source = """
    import SwiftUI
    struct Leaf: Identifiable { let id: Int }
    struct CardList<Item: Identifiable, Row: View>: View {
        let items: [Item]
        @ViewBuilder let row: (Item) -> Row
        var body: some View { VStack { ForEach(items) { item in row(item) } } }
    }
    struct ContentView: View {
        let leaves = [Leaf(id: 1)]
    \(helpers)
        var body: some View { list0 }
    }
    """
    let (time, result) = compileTime(source)
    guard case .compiled = result else {
        Issue.record("5,000 plain mixed generic view calls were rejected: \(result)")
        return
    }
    #expect(time < .seconds(10), "5,000 plain mixed generic view calls took \(time)")
}

@Test func overloadProbesInManyFieldDefaultsCompile() {
    let fields = (0..<2_100).map { "    let value\($0) = apply { $0 + \($0) }" }.joined(separator: "\n")
    let source = """
    import SwiftUI
    func apply(_ change: (Int) -> Int) -> Int { change(1) }
    func apply(_ change: (String) -> String) -> String { change("a") }
    struct ContentView: View {
    \(fields)
        var body: some View { Text("\\(value0)") }
    }
    """
    let result = compileProgram(source: source)
    guard case .compiled = result else {
        Issue.record("2,100 field defaults with overloaded calls were rejected: \(result)")
        return
    }
}

@Test func aTableWrittenOutsideAProbeKeepsNoJournal() {
    var created: JournaledDictionary<Int, [Int]> = [:]
    var seen: JournaledSet<Int> = []
    for value in 0..<1000 {
        created[0, default: []].append(value)
        created[value] = [value]
        seen.insert(value)
    }
    #expect(created.journalLength == 0)
    #expect(seen.journalLength == 0)
}

@Test func aTableWrittenInsideAProbeRecordsEachKeyOncePerMarkAndRollsBack() {
    var created: JournaledDictionary<Int, [Int]> = [:]
    created[0, default: []].append(-1)
    created.startRecording()
    let outer = created.mark()
    for value in 0..<1000 {
        created[0, default: []].append(value)
    }
    #expect(created.journalLength == 1)
    let inner = created.mark()
    created[0, default: []].append(1000)
    created[1] = [1]
    #expect(created.journalLength == 3)
    created.rollBack(to: inner)
    #expect(created[0]?.count == 1001)
    #expect(created[1] == nil)
    created[0, default: []].append(1001)
    created.rollBack(to: outer)
    #expect(created[0] == [-1])
    created.stopRecording()
    #expect(created.journalLength == 0)
}

private func manyChildViews(stacks: Int) -> String {
    let leaves = String(repeating: "                Leaf()\n", count: 1000)
    let body = String(repeating: "            VStack {\n\(leaves)            }\n", count: stacks)
    return "import SwiftUI\nstruct Leaf: View { var body: some View { EmptyView() } }\nstruct ContentView: View {\n    var body: some View {\n        ScrollView {\n\(body)        }\n    }\n}\n"
}

@Test func compileTimingsReportTheCPUTimeOfTheCompilingThread() {
    let timings = compileProgramTimed(source: manyChildViews(stacks: 4)).timings
    #expect(timings.cpuTime > .milliseconds(1))
    #expect(timings.cpuTime <= (timings.parse + timings.resolve + timings.emit) * 2 + .milliseconds(5))
}

@Test func fortyThousandChildViewsInOneBodyCompileWithoutCopyingTheirTable() {
    let (time, result) = compileTime(manyChildViews(stacks: 40))
    #expect(time < .seconds(4), "40,000 child views took \(time)")
    guard case .compiled = result else {
        Issue.record("40,000 child views were rejected")
        return
    }
}

private func helpersWithExponentialProbing(_ count: Int) -> String {
    let declaration = "func apply(_ change: (Int) -> Int) -> Int { change(1) }\nfunc apply(_ change: (String) -> String) -> String { change(\"a\") }"
    let inner = (0..<8).reduce("1") { inner, _ in "apply { _ in \(inner) }" }
    let helpers = (0..<count).map { "    func helper\($0)() -> some View { Text(\"\\(\(inner))\") }\n" }.joined()
    return "import SwiftUI\n\(declaration)\nstruct ContentView: View {\n\(helpers)    var body: some View { helper0() }\n}\n"
}

@Test func manyBodiesThatExhaustTheirBudgetStopAtTheProgramCap() {
    let (time, result) = compileTime(helpersWithExponentialProbing(1000))
    #expect(time < .seconds(20), "1,000 bodies with exponential probing took \(time)")
    guard case .rejected(let diagnostics) = result else {
        Issue.record("1,000 bodies with exponential probing compiled")
        return
    }
    #expect(diagnostics.allSatisfy { $0.code == .ambiguous }, "\(diagnostics.prefix(3))")
}

@Test func overloadProbesInManyStaticInitializersCompile() {
    let declaration = "func apply(_ change: (Int) -> Int) -> Int { change(1) }\nfunc apply(_ change: (String) -> String) -> String { change(\"a\") }"
    let statics = (0..<2100).map { "    static let v\($0) = apply { $0 + \($0) }\n" }.joined()
    let source = "import SwiftUI\n\(declaration)\nenum K {\n\(statics)}\nstruct ContentView: View { var body: some View { Text(\"\\(K.v2099)\") } }\n"
    guard case .compiled = compileProgram(source: source) else {
        Issue.record("2,100 static initializers with overloaded calls were rejected")
        return
    }
}
