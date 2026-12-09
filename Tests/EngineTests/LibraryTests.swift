import Engine
import EngineBytecode
import EngineIR
import EngineVM
import Foundation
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

@Test(arguments: [
    "var keys: [Int: Int] = [:]\nfor index in 0..<1_000_000 { keys[index] = index }\nprint(keys.count)",
    "var seen = Set<Int>()\nfor index in 0..<1_000_000 { seen.insert(index) }\nprint(seen.count)",
    "let values = Array(0..<1_000_000)\nprint(Set(values).count)",
    "let words = Array(repeating: \"a\", count: 1_000_000)\nprint(Dictionary(grouping: Array(0..<1_000_000), by: { $0 }).count, words.count)",
    "let big = Set(0..<5_000)\nvar hits = 0\nfor _ in 0..<1_000 { if big.isSubset(of: big) { hits += 1 } }\nprint(hits)",
])
func largeSetsAndDictionariesStopAtTheStepLimit(_ statements: String) {
    let start = ContinuousClock.now
    let result = runProgram(source: statements, limits: ResourceLimits(maximumSteps: 2_000_000))
    guard case .trapped(let trap) = result.outcome else {
        Issue.record("expected the step limit, got \(result.outcome)")
        return
    }
    #expect(trap.reason == "step limit exceeded")
    #expect(start.duration(to: .now) < .seconds(10), "a step-limited program ran for \(start.duration(to: .now))")
}

@Test(arguments: [
    "var seen = Set<Int>()\nvar lists: [[Int]] = []\nvar index = 0\nwhile true { seen.insert(index); lists.append(Array(repeating: index, count: 100_000)); index += 1 }",
    "var table: [Int: [Int]] = [:]\nvar index = 0\nwhile true { table[index] = Array(repeating: index, count: 10_000); index += 1 }",
    "var table: [String: Int] = [:]\nvar text = \"a\"\nwhile true { text += text; table[text] = text.count }",
])
func growingSetsAndDictionariesStopAtTheMemoryLimit(_ statements: String) {
    let result = runProgram(source: statements, limits: ResourceLimits(maximumHeapBytes: 1 << 24))
    guard case .trapped(let trap) = result.outcome else {
        Issue.record("expected the memory limit, got \(result.outcome)")
        return
    }
    #expect(trap.reason == "memory limit exceeded")
}

@Test func aDictionaryLiteralWithADuplicateKeyTrapsWithoutCrashingTheHost() {
    let result = runProgram(source: "let key = 1\nlet values = [key: \"a\", 1: \"b\"]\nprint(values.count)")
    guard case .trapped(let trap) = result.outcome else {
        Issue.record("expected a trap, got \(result.outcome)")
        return
    }
    #expect(trap.reason == "Dictionary literal contains duplicate keys")
}

@Test func theClockReadsTheHostsTime() {
    let source = """
    import SwiftUI
    let now = Date()
    print(now.timeIntervalSince1970)
    print(Date.now.timeIntervalSince(now) >= 0, abs(now.timeIntervalSinceNow) < 5, Calendar.current.isDateInToday(now))
    print(Calendar.current.isDateInTomorrow(Date(timeIntervalSinceNow: 86_400)), Calendar.current.isDateInYesterday(Date.now.addingTimeInterval(-86_400)))
    print(now.formatted(.relative(presentation: .named)))
    """
    let before = Date().timeIntervalSince1970
    let result = runProgram(source: source)
    let after = Date().timeIntervalSince1970
    guard case .completed = result.outcome else {
        Issue.record("expected the program to run, got \(result.outcome)")
        return
    }
    let lines = result.output.split(separator: "\n").map(String.init)
    let printed = Double(lines.first ?? "") ?? 0
    #expect(printed >= before - 1 && printed <= after + 1, "printed \(printed) outside \(before)...\(after)")
    #expect(lines.dropFirst().first == "true true true")
    #expect(lines.dropFirst(2).first == "true true")
    #expect(lines.count == 4)
}

@Test(arguments: [
    "print(Calendar.current.date(byAdding: .day, value: Int.max, to: Date(timeIntervalSince1970: 0)) == nil)",
    "print(Calendar.current.startOfDay(for: Date(timeIntervalSince1970: Double.nan)))",
    "print(Calendar.current.component(.year, from: Date(timeIntervalSince1970: -1e300)))",
    "print(Calendar.current.date(from: DateComponents(year: Int.max)) == nil)",
    "print(Date(timeIntervalSince1970: Double.infinity).formatted(date: .long, time: .complete))",
    "print(Date(timeIntervalSince1970: 1e13).formatted(.dateTime.year()))",
])
func extremeDatesTrapWithoutCrashingTheHost(_ statement: String) {
    let result = runProgram(source: "import SwiftUI\n" + statement)
    guard case .trapped(let trap) = result.outcome else {
        Issue.record("expected a trap, got \(result.outcome)")
        return
    }
    #expect(trap.reason == "date or date components out of the range the engine passes to Foundation")
}

@Test(arguments: [
    "print(Calendar.current.date(byAdding: .year, value: 1_000_000_000, to: Date(timeIntervalSince1970: 0)) != nil)",
    "print(Calendar.current.date(from: DateComponents(year: -1_000_000_000, month: 999_999_999)) != nil)",
    "var c = Calendar(identifier: .gregorian)\nc.timeZone = TimeZone(secondsFromGMT: 50_400)!\nprint(c.component(.hour, from: Date(timeIntervalSince1970: 999_999_999_999)))",
    "print(Date(timeIntervalSince1970: -999_999_999_999).formatted(), Date(timeIntervalSince1970: 999_999_999_999).formatted(.iso8601))",
])
func largeButAllowedDatesRunWithoutCrashingTheHost(_ statement: String) {
    let result = runProgram(source: "import SwiftUI\n" + statement)
    switch result.outcome {
    case .completed, .trapped:
        break
    case .rejected(let diagnostics):
        Issue.record("expected \(statement) to run, got \(diagnostics)")
    }
}

@Test(arguments: [
    "print(TimeZone(secondsFromGMT: Int.min) == nil)",
    "print(TimeZone(secondsFromGMT: Int.max) == nil)",
    "print(Calendar.current.date(byAdding: .day, value: Int.min, to: Date(timeIntervalSince1970: 0)) == nil)",
    "print(Calendar.current.date(from: DateComponents(year: Int.min)) == nil)",
    "print(Calendar.current.date(byAdding: DateComponents(day: Int.min), to: Date(timeIntervalSince1970: 0)) == nil)",
    "print(Calendar.current.dateComponents([.nanosecond], from: Date(timeIntervalSince1970: -900_000_000_000), to: Date(timeIntervalSince1970: 900_000_000_000)).nanosecond ?? 0)",
    "print(Calendar.current.dateComponents([.second, .nanosecond], from: Date(timeIntervalSince1970: 0), to: Date(timeIntervalSince1970: 999_999_999_999)).nanosecond ?? 0)",
])
func smallestIntegersInDateCallsNeverCrashTheHost(_ statement: String) {
    let result = runProgram(source: "import SwiftUI\n" + statement)
    switch result.outcome {
    case .completed, .trapped:
        break
    case .rejected(let diagnostics):
        Issue.record("expected \(statement) to run, got \(diagnostics)")
    }
}

@Test func aDatePickerRangeEvaluatesEachBoundOnceAfterItsTitle() throws {
    let source = """
    import SwiftUI

    func title() -> String { print("title"); return "When" }
    func start() -> Date { print("start"); return Date(timeIntervalSince1970: 0) }
    func end() -> Date { print("end"); return Date(timeIntervalSince1970: 86_400) }

    struct ContentView: View {
        @State private var day = Date(timeIntervalSince1970: 3_600)

        var body: some View {
            DatePicker(title(), selection: $day, in: start()...end())
        }
    }
    """
    guard case .compiled(let compiled) = compileProgram(source: source) else {
        Issue.record("the date picker was rejected")
        return
    }
    let result = evaluateRootView(compiled)
    guard case .rendered = result.outcome else {
        Issue.record("expected a view, got \(result.outcome)")
        return
    }
    #expect(result.output == "title\nstart\nend\n")
}

@Test(arguments: [
    "Color(red: 1, green: 0, blue: 0) == Color(red: 0.5, green: 0, blue: 0)",
    "Color(red: 1, green: 0, blue: 0) == Color(white: 1)",
    "Color(red: 0, green: 0, blue: 0) == Color(red: -0.0, green: 0, blue: 0)",
    "Color.red.opacity(0.5) == Color.red.opacity(0.25)",
    "Color.white == Color(white: 1)",
    "Color.black == Color(red: 0, green: 0, blue: 0)",
    "Color(white: 0, opacity: 0) == .clear",
    "Color.white == Color.red.opacity(1)",
])
func colorsBuiltInDifferentWaysStopInsteadOfGuessing(_ comparison: String) {
    let result = runProgram(source: "import SwiftUI\nprint(\"start\")\nprint(\(comparison))\n")
    guard case .trapped(let trap) = result.outcome else {
        Issue.record("expected \(comparison) to stop, got \(result.outcome)")
        return
    }
    #expect(trap.reason == TrapReason.colorsBuiltDifferently.message)
    #expect(result.output == "start\n")
}

@Test func exhaustivenessChecksStopAfterABoundedAmountOfWork() {
    let columns = 14
    func row(_ marks: [Int: String]) -> String {
        let fields = (0..<columns).map { marks[$0].map { ".\($0)" } ?? "_" }
        return "case .w(\(fields.joined(separator: ", "))): print(0)"
    }
    var rows = (0..<(columns - 1)).map { row([$0: "a", columns - 1: "a"]) }
    rows.append(row([columns - 1: "b"]))
    rows.append(row(Dictionary(uniqueKeysWithValues: (0..<(columns - 1)).map { ($0, "b") })))
    let repeated = Array(repeating: rows, count: 200).flatMap { $0 }
    let payload = Array(repeating: "Bit", count: columns).joined(separator: ", ")
    let source = """
    enum Bit { case a, b }
    enum Wide { case w(\(payload)) }
    func check(_ value: Wide) {
        switch value {
        \(repeated.joined(separator: "\n    "))
        }
    }
    """
    let start = ContinuousClock.now
    let result = runProgram(source: source)
    #expect(start.duration(to: .now) < .seconds(3), "the exhaustiveness check ran for \(start.duration(to: .now))")
    guard case .rejected(let diagnostics) = result.outcome else {
        Issue.record("expected a rejection, got \(result.outcome)")
        return
    }
    #expect(diagnostics.first?.code == .nonExhaustiveSwitch)
}

@Test(arguments: ["0.0", "-1.0", "2.0", "0.0001", "1.5"])
func aComputedSliderStepThatSwiftUICannotTakeStops(step: String) {
    let source = """
    import SwiftUI

    struct ContentView: View {
        @State private var value = 0.5
        @State private var step = \(step)

        var body: some View {
            Slider(value: $value, in: 0...1, step: step)
        }
    }
    """
    guard case .compiled(let compiled) = compileProgram(source: source) else {
        Issue.record("expected \(step) to compile")
        return
    }
    let session = ProgramSession(compiled)
    defer { _ = session.close() }
    guard case .trapped(let trap) = session.outcome else {
        Issue.record("expected step \(step) to stop, got \(session.outcome)")
        return
    }
    #expect(trap.reason == TrapReason.invalidSliderStep.message)
}

@Test func libraryFunctionsAndOperationsMatchByRawValueAndName() {
    #expect(LibraryFunction.allCases.count == LibraryOperation.allCases.count)
    for (function, operation) in zip(LibraryFunction.allCases, LibraryOperation.allCases) {
        #expect(function.rawValue == operation.rawValue)
        #expect(LibraryOperation(rawValue: function.rawValue) == operation)
        #expect(String(describing: function) == String(describing: operation))
    }
}
