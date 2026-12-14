import Engine
import EngineBytecode
import EngineDiagnostics
import Testing

@Test func aDefaultImplementationThatCallsItsOwnRequirementStopsAtTheCallDepthLimit() {
    let source = """
    protocol Loop {
        func step() -> Int
    }

    extension Loop {
        func step() -> Int { step() + 1 }
    }

    struct Spin: Loop {}

    let value: any Loop = Spin()
    print("start")
    print(value.step())
    """
    let result = runProgram(source: source)
    #expect(result.output == "start\n")
    guard case .trapped(let trap) = result.outcome else {
        Issue.record("outcome was \(result.outcome)")
        return
    }
    #expect(trap.reason == TrapReason.callDepthExceeded.message)
}

@Test func witnessesThatCallEachOtherThroughExistentialsStopAtTheCallDepthLimit() {
    let source = """
    protocol Ping {
        func ping(_ depth: Int) -> Int
    }

    struct Left: Ping {
        func ping(_ depth: Int) -> Int {
            let other: any Ping = Right()
            return other.ping(depth + 1)
        }
    }

    struct Right: Ping {
        func ping(_ depth: Int) -> Int {
            let other: any Ping = Left()
            return other.ping(depth + 1)
        }
    }

    print(Left().ping(0))
    """
    guard case .trapped(let trap) = runProgram(source: source).outcome else {
        Issue.record("mutual recursion through witnesses did not trap")
        return
    }
    #expect(trap.reason == TrapReason.callDepthExceeded.message)
}

private func conformers(_ count: Int) -> String {
    let types = (0..<count).map { "struct S\($0): Tagged { var tag: Int { \($0) } }" }.joined(separator: "\n")
    return """
    protocol Tagged {
        var tag: Int { get }
    }
    \(types)
    let value: any Tagged = S0()
    print(value.tag)
    """
}

@Test func aProtocolTakesAtMostTwoHundredFiftySixConformers() {
    guard case .compiled = compileProgram(source: conformers(256)) else {
        Issue.record("256 conformers were rejected")
        return
    }
    guard case .rejected(let diagnostics) = compileProgram(source: conformers(257)) else {
        Issue.record("257 conformers were accepted")
        return
    }
    #expect(diagnostics.contains { $0.code == .unsupportedSyntax && $0.item.contains("more than 256") }, "\(diagnostics)")
}

private func requirements(_ count: Int, defaults: Bool) -> String {
    let lines = (0..<count).map { "    func m\($0)() -> Int" }.joined(separator: "\n")
    let defaultLines = defaults ? "extension P {\n" + (0..<count).map { "    func m\($0)() -> Int { \($0) }" }.joined(separator: "\n") + "\n}\n" : ""
    return "protocol P {\n\(lines)\n}\n\(defaultLines)"
}

private let longestCompileSeconds = 20.0

private func compileTime(_ source: String) -> (outcome: CompileResult, seconds: Double) {
    let start = ContinuousClock.now
    let outcome = compileProgram(source: source)
    let elapsed = ContinuousClock.now - start
    return (outcome, Double(elapsed.components.seconds) + Double(elapsed.components.attoseconds) / 1e18)
}

@Test func twentyThousandRequirementsAndFifteenThousandGenericFunctionsStopWithADiagnostic() {
    let generics = (0..<15_000).map { "func g\($0)<T: P>(_ t: T) {}" }.joined(separator: "\n")
    let result = compileTime(requirements(20_000, defaults: false) + generics)
    guard case .rejected(let diagnostics) = result.outcome else {
        Issue.record("the program was accepted")
        return
    }
    #expect(diagnostics.contains { $0.item.contains("more than 256 requirements") }, "\(diagnostics.prefix(3))")
    #expect(result.seconds < longestCompileSeconds, "took \(result.seconds) s")
}

@Test func sixThousandDefaultedRequirementsAndManyConformersStopWithADiagnostic() {
    let conformers = (0..<256).map { "struct S\($0): P {}" }.joined(separator: "\n")
    let result = compileTime(requirements(6_000, defaults: true) + conformers)
    guard case .rejected(let diagnostics) = result.outcome else {
        Issue.record("the program was accepted")
        return
    }
    #expect(diagnostics.contains { $0.item.contains("more than 256 requirements") }, "\(diagnostics.prefix(3))")
    #expect(result.seconds < longestCompileSeconds, "took \(result.seconds) s")
}

@Test func defaultsAndArchetypesAddNoDispatchCases() {
    let conformers = (0..<256).map { "struct S\($0): P {}" }.joined(separator: "\n")
    let generics = (0..<2_000).map { "func g\($0)<T: P>(_ t: T) -> Int { t.m0() }" }.joined(separator: "\n")
    let source = requirements(255, defaults: true) + conformers + "\n" + generics + "\nlet value: any P = S7()\nprint(value.m3(), g5(S9()))"
    let result = compileTime(source)
    guard case .compiled = result.outcome else {
        Issue.record("the program was rejected: \(result.outcome)")
        return
    }
    #expect(result.seconds < longestCompileSeconds, "took \(result.seconds) s")
}

@Test func manyCallsOfAGenericFunctionOverATypeWithManyMembersCompileQuickly() {
    let members = (0..<30_000).map { "    func m\($0)() {}" }.joined(separator: "\n")
    let calls = Array(repeating: "g(s)", count: 50_000).joined(separator: "\n")
    let source = "protocol P {}\nstruct S: P {\n\(members)\n}\nfunc g<T: P>(_ t: T) {}\nlet s = S()\n\(calls)"
    let result = compileTime(source)
    guard case .compiled = result.outcome else {
        Issue.record("the program was rejected: \(result.outcome)")
        return
    }
    #expect(result.seconds < longestCompileSeconds, "took \(result.seconds) s")
}

@Test func manyConstrainedGenericFunctionsShareOneArchetypeCaseBesideManyExistentialFields() {
    let generics = (0..<12_000).map { "func g\($0)<T: P>(_ t: T) {}" }.joined(separator: "\n")
    let fields = (0..<5_000).map { "    let f\($0): any P" }.joined(separator: "\n")
    let source = "import SwiftUI\nprotocol P {}\nstruct S: P {}\n\(generics)\nstruct Holder: View {\n\(fields)\n    var body: some View { Text(\"a\") }\n}\nstruct ContentView: View {\n    var body: some View { Text(\"b\") }\n}"
    let result = compileTime(source)
    guard case .compiled = result.outcome else {
        Issue.record("the program was rejected: \(result.outcome)")
        return
    }
    #expect(result.seconds < longestCompileSeconds, "took \(result.seconds) s")
}

@Test func ownWitnessesPastTheProgramLimitStopWithADiagnostic() {
    let requirements = (0..<256).map { "    var f\($0): Int { get }" }.joined(separator: "\n")
    let fields = (0..<256).map { "let f\($0): Int" }.joined(separator: "; ")
    let types = (0..<256).map { "struct S\($0): P\($0 == 0 ? ", Q" : "") { \(fields) }" }.joined(separator: "\n")
    let source = "protocol P {\n\(requirements)\n}\nprotocol Q {\n    var f0: Int { get }\n}\n\(types)"
    let result = compileTime(source)
    guard case .rejected(let diagnostics) = result.outcome else {
        Issue.record("the program was accepted")
        return
    }
    #expect(diagnostics.contains { $0.item.contains("more than 65536 witnesses") }, "\(diagnostics.prefix(3))")
    #expect(result.seconds < 10, "took \(result.seconds) s")
}

@Test func copiesOfALargeArrayCountTowardTheStepLimit() {
    let source = """
    var values: [Int] = []
    var total = 0
    for index in 0..<20_000 {
        let snapshot = values
        values.append(index)
        total += snapshot.count
    }
    print(values.count, total)
    """
    let result = runProgram(source: source, limits: ResourceLimits(maximumSteps: 1_000_000))
    guard case .trapped(let trap) = result.outcome else {
        Issue.record("outcome was \(result.outcome)")
        return
    }
    #expect(trap.reason == TrapReason.stepLimitExceeded.message)
}

@Test(arguments: [1, 100])
func copyChargesStopAProgramAtTheSamePointAtAnyStepQuantum(stepQuantum: Int) {
    let source = """
    var values: [Int] = []
    var total = 0
    for index in 0..<20_000 {
        let snapshot = values
        values.append(index)
        total += snapshot.count
        print(index)
    }
    print(values.count, total)
    """
    let limits = ResourceLimits(maximumSteps: 1_000_000)
    let whole = runProgram(source: source, limits: limits)
    let sliced = runProgram(source: source, limits: limits, stepQuantum: stepQuantum)
    guard case .trapped(let trap) = whole.outcome, case .trapped = sliced.outcome else {
        Issue.record("outcomes were \(whole.outcome) and \(sliced.outcome)")
        return
    }
    #expect(trap.reason == TrapReason.stepLimitExceeded.message)
    #expect(whole.output == sliced.output)
}

@Test func fortyThousandProtocolsStopWithADiagnostic() {
    let source = (0..<40_000).map { "protocol P\($0) {}" }.joined(separator: "\n")
    let result = compileTime(source)
    guard case .rejected(let diagnostics) = result.outcome else {
        Issue.record("the program was accepted")
        return
    }
    #expect(diagnostics.contains { $0.item.contains("more than 256 protocols") }, "\(diagnostics.prefix(3))")
    #expect(result.seconds < longestCompileSeconds, "took \(result.seconds) s")
}

@Test func twentyThousandExtensionOnlyMembersStopWithADiagnostic() {
    let members = (0..<20_000).map { "    func m\($0)() {}" }.joined(separator: "\n")
    let conformers = (0..<256).map { "struct S\($0): P {}" }.joined(separator: "\n")
    let result = compileTime("protocol P {}\nextension P {\n\(members)\n}\n\(conformers)")
    guard case .rejected(let diagnostics) = result.outcome else {
        Issue.record("the program was accepted")
        return
    }
    #expect(diagnostics.contains { $0.item.contains("more than 1024 members") }, "\(diagnostics.prefix(3))")
    #expect(result.seconds < longestCompileSeconds, "took \(result.seconds) s")
}
