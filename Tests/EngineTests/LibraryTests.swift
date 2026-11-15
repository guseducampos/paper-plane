import Engine
import EngineVM
import Testing

private let hostileFormats = [
    "%n", "%s", "%p", "%c", "%S", "%C", "%ls", "%hhd", "%hd", "%zd", "%jd", "%qd", "%*d", "%.*f", "%1$d", "%2$@",
    "%999d", "%.999f", "%100d", "%", "abc%", "%-", "%ll", "%\u{301}d", "%\u{0}d", "%d%n", "%lld%s", "%-+ 0#'+d",
    String(repeating: "%d", count: 17), "%@%d", "%5@", "%.2@", "%Lf", "%llf", "%lc",
]

@Test(arguments: hostileFormats)
func hostileFormatStringsAreRejected(_ format: String) {
    let escaped = format.unicodeScalars.map { $0.isASCII && $0.value >= 32 ? String($0) : "\\u{\(String($0.value, radix: 16))}" }.joined()
    let source = "import SwiftUI\nprint(String(format: \"\(escaped.replacingOccurrences(of: "\"", with: "\\\""))\", 1, 2.5, \"x\"))\n"
    guard case .rejected = runProgram(source: source).outcome else {
        Issue.record("expected \(escaped) to be rejected")
        return
    }
}

@Test(arguments: ["%d", "%f", "%@"], ["1", "2.5", "\"x\"", "true", "[1]", "Optional(1)"])
func formatArgumentsOfTheWrongTypeAreRejected(_ format: String, _ argument: String) {
    let matches = (format == "%d" && argument == "1") || (format == "%f" && argument == "2.5") || (format == "%@" && argument == "\"x\"")
    let source = "import SwiftUI\nprint(String(format: \"\(format)\", \(argument)))\n"
    let outcome = runProgram(source: source).outcome
    if matches {
        guard case .completed = outcome else {
            Issue.record("expected String(format: \(format), \(argument)) to run, got \(outcome)")
            return
        }
    } else {
        guard case .rejected = outcome else {
            Issue.record("expected String(format: \(format), \(argument)) to be rejected, got \(outcome)")
            return
        }
    }
}

@Test(arguments: [
    "print(String(repeating: \"x\", count: Int.max).count)",
    "print(String(repeating: \"xy\", count: 1_099_511_627_776).count)",
    "print(Array(repeating: 0, count: Int.max).count)",
    "print(Array(repeating: \"x\", count: 1_099_511_627_776).count)",
    "print(Array(0...Int.max).count)",
    "print((0..<Int.max).map { $0 }.count)",
    "print(Array(Int.min..<Int.max).count)",
    "var text = \"ab\"\nwhile true { text = text.replacingOccurrences(of: \"a\", with: \"aaaa\") }",
    "var items = [1]\nwhile true { items += items }",
    "var items = [1]\nwhile true { items.append(contentsOf: items) }",
    "var items = [1]\nwhile true { items = items + items }",
    "var text = \"ab\"\nwhile true { text = String(repeating: text, count: 3) }",
    "var parts = [\"a\"]\nwhile true { parts = (parts.joined(separator: \",\") + \",\").components(separatedBy: \"\") + parts + parts }",
])
func hugeLibraryResultsStopAtTheMemoryLimit(_ statement: String) {
    let result = runProgram(source: "import SwiftUI\n" + statement, limits: ResourceLimits(maximumHeapBytes: 1 << 24))
    guard case .trapped(let trap) = result.outcome else {
        Issue.record("expected a trap, got \(result.outcome)")
        return
    }
    #expect(trap.reason == "memory limit exceeded")
}

@Test func searchingALongStringChargesSteps() {
    let source = """
    import SwiftUI
    let text = String(repeating: "a", count: 1_000_000)
    var found = 0
    for _ in 0..<1_000 {
        if text.contains("b") { found += 1 }
    }
    print(found)
    """
    let result = runProgram(source: source, limits: ResourceLimits(maximumSteps: 100_000))
    guard case .trapped(let trap) = result.outcome else {
        Issue.record("expected the step limit, got \(result.outcome)")
        return
    }
    #expect(trap.reason == "step limit exceeded")
}

@Test(arguments: [
    "_ = \"abc\".prefix(-1)",
    "_ = [1].suffix(-2)",
    "_ = String(repeating: \"a\", count: -1)",
    "_ = Array(repeating: 1, count: -1)",
    "_ = Int.random(in: 3..<3)",
    "_ = Double.random(in: 1.0..<1.0)",
    "_ = Double.random(in: 0.0...Double.infinity)",
    "_ = Double.random(in: Double.nan...1.0)",
    "var a = [1]\na.removeFirst(2)",
    "var a = [1]\na.removeLast(-1)",
    "var a = [1]\na.swapAt(0, -1)",
    "for _ in stride(from: 0, to: 1, by: 0) {}",
    "let r = 3...1\nprint(r.count)",
    "print((Int.min...Int.max).count)",
])
func libraryPreconditionsTrapWithoutCrashingTheHost(_ statement: String) {
    let result = runProgram(source: "import SwiftUI\n" + statement)
    switch result.outcome {
    case .trapped, .rejected:
        break
    case .completed:
        Issue.record("expected \(statement) to stop")
    }
}
