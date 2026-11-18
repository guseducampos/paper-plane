import Engine
import EngineDiagnostics
import Testing

private func specializations(_ count: Int) -> String {
    let types = (0..<count).map { "struct S\($0) {}" }.joined(separator: "\n")
    let uses = (0..<count).map { "let box\($0): Box<S\($0)> = Box(value: S\($0)())" }.joined(separator: "\n")
    return """
    struct Box<Value> {
        let value: Value
    }
    \(types)
    \(uses)
    print("done")
    """
}

@Test func genericTypesTakeAtMostSixtyFourSpecializations() {
    guard case .compiled = compileProgram(source: specializations(64)) else {
        Issue.record("64 specializations were rejected")
        return
    }
    guard case .rejected(let diagnostics) = compileProgram(source: specializations(65)) else {
        Issue.record("65 specializations were accepted")
        return
    }
    #expect(diagnostics.contains { $0.code == .unsupportedSyntax && $0.item.contains("more than 64") }, "\(diagnostics)")
}

@Test func aGenericTypeThatNestsItselfDeeperStopsWithADiagnostic() {
    let source = """
    indirect enum Nest<Value> {
        case leaf(Value)
        case deeper(Nest<[Value]>)
    }
    let nest: Nest<Int> = .leaf(1)
    """
    guard case .rejected(let diagnostics) = compileProgram(source: source) else {
        Issue.record("the self-nesting generic type was accepted")
        return
    }
    #expect(diagnostics.contains { $0.item.contains("uses itself") }, "\(diagnostics)")
}

private func functionSpecializations(_ count: Int) -> String {
    let types = (0..<count).map { "struct S\($0) {}" }.joined(separator: "\n")
    let uses = (0..<count).map { "let value\($0) = first([S\($0)()])" }.joined(separator: "\n")
    return """
    func first<T>(_ items: [T]) -> T? {
        items.first
    }
    \(types)
    \(uses)
    print("done")
    """
}

@Test func genericFunctionsTakeAtMostSixtyFourSpecializations() {
    guard case .compiled = compileProgram(source: functionSpecializations(64)) else {
        Issue.record("64 function specializations were rejected")
        return
    }
    guard case .rejected(let diagnostics) = compileProgram(source: functionSpecializations(65)) else {
        Issue.record("65 function specializations were accepted")
        return
    }
    #expect(diagnostics.contains { $0.code == .unsupportedSyntax && $0.item.contains("more than 64 uses of generic functions") }, "\(diagnostics)")
}

@Test func aGenericFunctionCalledAgainWithTheSameTypesReusesItsSpecialization() {
    let source = """
    func first<T>(_ items: [T]) -> T? {
        items.first
    }
    \((0..<200).map { "let value\($0) = first([\($0)])" }.joined(separator: "\n"))
    print(value199 ?? 0)
    """
    guard case .compiled = compileProgram(source: source) else {
        Issue.record("200 calls with one type were rejected")
        return
    }
}

@Test func manyGenericDeclarationsFormingBranchingChainsStayBoundedAtResolve() {
    var declarations = "struct G0<T> {\n    var a: T\n}\n"
    for level in 1..<400 {
        declarations += "struct G\(level)<T> {\n    var a: G\(level - 1)<T>\n    var b: G\(level - 1)<[T]>\n}\n"
    }
    let source = "import SwiftUI\n\n\(declarations)\nprint(1)\n"
    let start = ContinuousClock.now
    let result = compileProgram(source: source)
    let elapsed = ContinuousClock.now - start
    #expect(elapsed < .seconds(3), "resolving took \(elapsed)")
    guard case .rejected(let diagnostics) = result else {
        Issue.record("the program compiled")
        return
    }
    #expect(diagnostics.contains { $0.item.contains("generic types") })
}

private let mixedCardList = """
struct CardList<Item: Identifiable, Row: View>: View {
    let items: [Item]
    @ViewBuilder let row: (Item) -> Row
    var body: some View { VStack { ForEach(items) { item in row(item) } } }
}
"""

private func mixedViewSpecializations(_ count: Int) -> String {
    let types = (0..<count).map { "struct S\($0): Identifiable { let id: Int }" }.joined(separator: "\n")
    let uses = (0..<count).map { "let list\($0) = CardList(items: [S\($0)(id: \($0))]) { Text(\"\\($0.id)\") }" }.joined(separator: "\n")
    return """
    import SwiftUI
    \(mixedCardList)
    \(types)
    \(uses)
    print("done")
    """
}

@Test func mixedGenericViewsTakeAtMostSixtyFourSpecializations() {
    guard case .compiled = compileProgram(source: mixedViewSpecializations(64)) else {
        Issue.record("64 mixed generic view specializations were rejected")
        return
    }
    guard case .rejected(let diagnostics) = compileProgram(source: mixedViewSpecializations(65)) else {
        Issue.record("65 mixed generic view specializations were accepted")
        return
    }
    #expect(diagnostics.contains { $0.code == .unsupportedSyntax && $0.item.contains("more than 64") }, "\(diagnostics)")
}

@Test func mixedGenericViewsWithOneDataTypeShareOneSpecialization() {
    let uses = (0..<100).map { "let list\($0) = CardList(items: [Leaf(id: \($0))]) { Text(\"\\($0.id)\") }" }.joined(separator: "\n")
    let source = "import SwiftUI\n\(mixedCardList)\nstruct Leaf: Identifiable { let id: Int }\n\(uses)\nprint(\"done\")\n"
    guard case .compiled = compileProgram(source: source) else {
        Issue.record("one data type used 100 times was rejected")
        return
    }
}

@Test func mixedGenericViewsNestedDeepRender() {
    let nested = (0..<40).map { _ in "CardList(items: [Leaf(id: 1)]) { _ in" }.joined(separator: " ") + " Text(\"deep\") " + String(repeating: "}", count: 40)
    let source = "import SwiftUI\n\(mixedCardList)\nstruct Leaf: Identifiable { let id: Int }\nstruct ContentView: View {\n    var body: some View {\n        \(nested)\n    }\n}\n"
    guard case .compiled(let compiled) = compileProgram(source: source) else {
        Issue.record("nested mixed generic views were rejected")
        return
    }
    let rendered = evaluateRootView(compiled)
    guard case .rendered = rendered.outcome else {
        Issue.record("nested mixed generic views did not render: \(rendered.outcome)")
        return
    }
    #expect(rendered.leftover == LeakReport(liveObjects: 0, liveBytes: 0))
}
