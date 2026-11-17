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
