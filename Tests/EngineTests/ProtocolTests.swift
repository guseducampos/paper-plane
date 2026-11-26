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
