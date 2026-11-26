import Engine
import Foundation
import Testing

private let mixedUnit = "ae\u{301}👍🏽🇧🇷👨‍👩‍👧‍👦 1"
private let largeTextDeclaration = "let text = String(repeating: \"\(mixedUnit)\", count: 25_000)\n"
private let largeCharacterCount = 25_000 * 8

private func secondsToRun(_ source: String, limits: ResourceLimits = ResourceLimits()) -> (RunResult, Double) {
    let start = Date()
    let result = runProgram(source: source, limits: limits)
    return (result, Date().timeIntervalSince(start))
}

@Test(arguments: [
    "var seen = 0\nfor character in text { if character == \"👍🏽\" { seen += 1 } }\nprint(seen)",
    "print(text.count)",
    "print(Array(text).count)",
    "print(text.map { $0.isLetter }.count)",
    "print(text.filter { $0 != \" \" }.count)",
    "print(text.reduce(0) { total, _ in total + 1 })",
    "print(Set(text).count)",
    "print(text.split(whereSeparator: { $0 == \" \" }).count)",
    "print(String(text.reversed()).count)",
])
func largeStringsWalkTheirCharactersInLinearTime(_ statement: String) {
    let (result, seconds) = secondsToRun(largeTextDeclaration + statement)
    guard case .completed = result.outcome else {
        Issue.record("expected \(statement) to complete, got \(result.outcome)")
        return
    }
    let printed = Int(result.output.trimmingCharacters(in: .whitespacesAndNewlines)) ?? -1
    #expect(printed > 0 && printed <= largeCharacterCount, "\(statement) printed \(result.output)")
    #expect(seconds < 20, "\(statement) took \(seconds) seconds")
}

@Test(arguments: [
    "for character in text { _ = character }",
    "print(Array(text).count)",
    "print(text.map { $0 }.count)",
    "print(text.filter { $0 != \" \" }.count)",
    "print(Set(text).count)",
])
func charactersOfALargeStringCountTowardTheMemoryLimit(_ statement: String) {
    let result = runProgram(source: largeTextDeclaration + statement, limits: ResourceLimits(maximumHeapBytes: 1 << 22))
    guard case .trapped(let trap) = result.outcome else {
        Issue.record("expected the memory limit, got \(result.outcome)")
        return
    }
    #expect(trap.reason == "memory limit exceeded")
}

@Test func countingALargeStringInALoopChargesSteps() {
    let source = largeTextDeclaration + """
    var index = 0
    while index < text.count {
        index += 1
    }
    print(index)
    """
    let (result, seconds) = secondsToRun(source, limits: ResourceLimits(maximumSteps: 1_000_000))
    guard case .trapped(let trap) = result.outcome else {
        Issue.record("expected the step limit, got \(result.outcome)")
        return
    }
    #expect(trap.reason == "step limit exceeded")
    #expect(seconds < 20, "took \(seconds) seconds")
}

@Test(arguments: [1, 3])
func aStringLoopPausedMidwayGivesTheSameOutput(stepQuantum: Int) {
    let source = """
    var out = ""
    for character in "a\u{301}👍🏽x🇧🇷" {
        out.append(character)
        print(out.count, character)
    }
    let parts = "a b  c".split(maxSplits: 2, omittingEmptySubsequences: false, whereSeparator: { $0 == " " })
    print(parts, "xyz".prefix(while: { $0 != "z" }), "e\u{301}é".filter { $0 == "é" })
    """
    let whole = runProgram(source: source)
    let sliced = runProgram(source: source, stepQuantum: stepQuantum)
    guard case .completed = whole.outcome else {
        Issue.record("expected the program to complete, got \(whole.outcome)")
        return
    }
    #expect(whole.output == sliced.output)
    #expect(whole.output.contains("[\"a\", \"b\", \" c\"]"))
}
