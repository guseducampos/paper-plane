import Engine
import EngineDiagnostics
import Testing

private let extremeLiterals: [(text: String, value: Int)] = [
    ("-9223372036854775808", Int.min),
    ("9223372036854775807", Int.max),
    ("-1", -1),
    ("0", 0),
    ("1", 1),
    ("32767", 32767),
    ("32768", 32768),
    ("-32768", -32768),
    ("-32769", -32769),
]

private let startingValues = [Int.min, -1, 0, 5, Int.max]

private enum Operation: String, CaseIterable {
    case add = "+"
    case subtract = "-"
    case multiply = "*"
    case divide = "/"
    case remainder = "%"

    func apply(_ left: Int, _ right: Int) -> (value: Int, trap: String?) {
        switch self {
        case .add: report(left.addingReportingOverflow(right))
        case .subtract: report(left.subtractingReportingOverflow(right))
        case .multiply: report(left.multipliedReportingOverflow(by: right))
        case .divide: right == 0 ? (0, "division by zero") : report(left.dividedReportingOverflow(by: right))
        case .remainder: right == 0 ? (0, "division by zero") : report(left.remainderReportingOverflow(dividingBy: right))
        }
    }

    private func report(_ result: (partialValue: Int, overflow: Bool)) -> (value: Int, trap: String?) {
        result.overflow ? (0, "arithmetic overflow") : (result.partialValue, nil)
    }
}

private func startingLiteral(_ value: Int) -> String {
    value == Int.min ? "Int.min" : "\(value)"
}

@Test(arguments: Operation.allCases, [false, true])
private func extremeLiteralsCompileAndRunAsSwiftDoes(operation: Operation, compound: Bool) {
    for start in startingValues {
        for literal in extremeLiterals {
            let statement = compound
                ? "x \(operation.rawValue)= \(literal.text)\nprint(x)"
                : "print(x \(operation.rawValue) \(literal.text))"
            let source = "var x = \(startingLiteral(start))\nprint(\"start\")\n\(statement)\n"
            let expected = operation.apply(start, literal.value)
            let result = runProgram(source: source)
            switch result.outcome {
            case .completed:
                #expect(expected.trap == nil, "\(source) completed, Swift stops with \(expected.trap ?? "")")
                #expect(result.output == "start\n\(expected.value)\n", "\(source)")
            case .trapped(let trap):
                #expect(trap.reason == expected.trap, "\(source) stopped with \(trap.reason)")
                #expect(trap.line == 3, "\(source)")
                #expect(result.output == "start\n", "\(source)")
            case .rejected(let diagnostics):
                guard literal.value == 0, operation == .divide || operation == .remainder else {
                    Issue.record("\(source) was rejected: \(diagnostics)")
                    continue
                }
                #expect(diagnostics.count == 1, "\(source)")
                #expect(diagnostics.first?.code == .invalidConstant, "\(source)")
                #expect(diagnostics.first?.item == "division by zero", "\(source)")
                #expect(diagnostics.first?.line == 3, "\(source)")
            }
        }
    }
}

private let variableDivisors: [(name: String, value: Int)] = [("zero", 0), ("minusOne", -1)]

@Test(arguments: [Operation.divide, .remainder], [false, true])
private func divisorsHeldInVariablesTrapAsSwiftDoes(operation: Operation, compound: Bool) {
    for start in startingValues {
        for divisor in variableDivisors {
            let statement = compound
                ? "x \(operation.rawValue)= \(divisor.name)\nprint(x)"
                : "print(x \(operation.rawValue) \(divisor.name))"
            let source = "var x = \(startingLiteral(start))\nlet \(divisor.name) = \(divisor.value)\nprint(\"start\")\n\(statement)\n"
            let expected = operation.apply(start, divisor.value)
            let result = runProgram(source: source)
            switch result.outcome {
            case .completed:
                #expect(expected.trap == nil, "\(source) completed, Swift stops with \(expected.trap ?? "")")
                #expect(result.output == "start\n\(expected.value)\n", "\(source)")
            case .trapped(let trap):
                #expect(trap.reason == expected.trap, "\(source) stopped with \(trap.reason)")
                #expect(trap.line == 4, "\(source)")
                #expect(result.output == "start\n", "\(source)")
            case .rejected(let diagnostics):
                Issue.record("\(source) was rejected: \(diagnostics)")
            }
        }
    }
}
