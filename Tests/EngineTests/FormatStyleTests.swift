import Engine
import EngineBytecode
import EngineVM
import Testing

private func formattedProgram(_ expression: String) -> String {
    """
    import SwiftUI

    let length = LENGTH
    print("before")
    print(\(expression))
    """
}

private func viewTrap(_ source: String) -> RuntimeTrap? {
    guard case .compiled(let compiled) = compileProgram(source: source), case .trapped(let trap) = evaluateRootView(compiled).outcome else { return nil }
    return trap
}

private func trapCause(_ source: String) -> (TrapReason?, String) {
    let result = runProgram(source: source)
    guard case .trapped(let trap) = result.outcome else { return (nil, result.output) }
    return (trap.cause, result.output)
}

private let precisionExpressions = [
    "1.5.formatted(.number.precision(.fractionLength(length)))",
    "7.formatted(.percent.precision(.significantDigits(length)))",
    "2.5.formatted(.currency(code: \"USD\").precision(.fractionLength(length)))",
    "9.formatted(.currency(code: \"EUR\").precision(.significantDigits(length)).sign(strategy: .always()))",
]

@Test(arguments: ["-1", "-1_000_000_000", "Int.min"])
func aNegativePrecisionTrapsBeforeFoundationSeesIt(length: String) {
    for expression in precisionExpressions {
        let (cause, output) = trapCause(formattedProgram(expression).replacingOccurrences(of: "LENGTH", with: length))
        #expect(cause == .negativeFormatPrecision, "\(expression) with \(length)")
        #expect(output == "before\n")
    }
}

@Test(arguments: ["10_001", "1_000_000_000", "Int.max"])
func aHugePrecisionTrapsQuicklyInsteadOfBuildingAHugePattern(length: String) {
    let start = ContinuousClock.now
    for expression in precisionExpressions {
        let (cause, output) = trapCause(formattedProgram(expression).replacingOccurrences(of: "LENGTH", with: length))
        #expect(cause == .formatPrecisionTooLarge, "\(expression) with \(length)")
        #expect(output == "before\n")
    }
    #expect(start.duration(to: .now) < .seconds(2))
}

@Test func precisionsAtTheLimitAndExtremeRangesFormatInBoundedTime() {
    let start = ContinuousClock.now
    let result = runProgram(source: """
    import SwiftUI

    let lengths = [0, 999, 1000, 10_000]
    for length in lengths {
        print(1.5.formatted(.number.precision(.fractionLength(length))).count, 3.formatted(.percent.precision(.significantDigits(length))).count)
    }
    let ranges = [Int.min...Int.max, Int.min...(-1), 10_000...Int.max, 0...Int.max]
    let halfOpen = [Int.min..<Int.min, -5..<(-1), 2000..<3000, Int.max..<Int.max, Int.min..<Int.max]
    for range in halfOpen {
        print(1.5.formatted(.number.precision(.fractionLength(range))).count, 1234.formatted(.number.precision(.significantDigits(range))).count)
    }
    for range in ranges {
        print(1.5.formatted(.number.precision(.fractionLength(range))).count, 1234.formatted(.number.precision(.significantDigits(range))).count)
    }
    let values = [Double.infinity, -Double.infinity, Double.nan, 1e308, -5e-324]
    for value in values {
        print(value.formatted(.number.precision(.fractionLength(999)).notation(.scientific)).count, value.formatted(.currency(code: "USD").sign(strategy: .always())).count)
    }
    """)
    guard case .completed = result.outcome else {
        Issue.record("\(result.outcome)")
        return
    }
    #expect(result.output.split(separator: "\n").count == 18)
    #expect(result.output.utf8.count < 300)
    #expect(start.duration(to: .now) < .seconds(2))
}

@Test(arguments: [("-1", TrapReason.negativeFormatPrecision), ("Int.max", .formatPrecisionTooLarge), ("1_000_000_000", .formatPrecisionTooLarge)])
func aTextInterpolationWithABadPrecisionTrapsInTheVM(length: String, cause: TrapReason) {
    for part in ["\\(1.5, format: .number.precision(.fractionLength(length)))", "\\(4, format: .percent.precision(.significantDigits(length)))"] {
        let trap = viewTrap("""
        import SwiftUI

        struct ContentView: View {
            let length = \(length)
            var body: some View {
                Text("Value \(part)")
            }
        }
        """)
        #expect(trap?.cause == cause, "\(part) with \(length)")
    }
}

@Test func aReversedPrecisionRangeInATextInterpolationTraps() {
    let trap = viewTrap("""
    import SwiftUI

    struct ContentView: View {
        let low = 3
        let high = 1
        var body: some View {
            Text("Value \\(1.5, format: .number.precision(.fractionLength(low...high)))")
        }
    }
    """)
    #expect(trap?.cause == .invalidRange)
}
