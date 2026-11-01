import Engine
import Foundation
import Testing

private let repositoryRoot = URL(fileURLWithPath: #filePath)
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .deletingLastPathComponent()

private func corpusPrograms(_ directory: String) -> [URL] {
    let root = repositoryRoot.appending(path: "Conformance/\(directory)")
    let enumerator = FileManager.default.enumerator(at: root, includingPropertiesForKeys: nil)
    return (enumerator?.compactMap { $0 as? URL } ?? [])
        .filter { $0.pathExtension == "swift" }
        .sorted { $0.path < $1.path }
}

private func load(_ url: URL) throws -> String {
    try String(contentsOf: url, encoding: .utf8)
}

private let programsWithReferenceCycles: Set<String> = ["self-referencing-closure.swift"]

@Test(arguments: corpusPrograms("Accepted").filter { !programsWithReferenceCycles.contains($0.lastPathComponent) })
func acceptedProgramsLeakNoHeapObjects(program: URL) throws {
    let report = try #require(measureLeaks(source: try load(program)))
    #expect(report == LeakReport(liveObjects: 0, liveBytes: 0), "\(program.lastPathComponent)")
}

@Test(arguments: corpusPrograms("Accepted"))
func pausingEveryFewStepsDoesNotChangeOutput(program: URL) throws {
    let source = try load(program)
    let whole = runProgram(source: source)
    let sliced = runProgram(source: source, stepQuantum: 3)
    #expect(whole.output == sliced.output, "\(program.lastPathComponent)")
}

@Test func infiniteLoopStopsAtTheStepLimit() {
    let limits = ResourceLimits(maximumSteps: 10_000)
    let result = runProgram(source: "var x = 0\nwhile true { x += 1 }", limits: limits)
    guard case .trapped(let trap) = result.outcome else {
        Issue.record("expected a trap, got \(result.outcome)")
        return
    }
    #expect(trap.reason == "step limit exceeded")
}

@Test func unboundedRecursionStopsAtTheCallDepthLimit() {
    let source = "func down(_ n: Int) -> Int { down(n + 1) + 1 }\nprint(down(0))"
    let result = runProgram(source: source, limits: ResourceLimits(maximumCallDepth: 500))
    guard case .trapped(let trap) = result.outcome else {
        Issue.record("expected a trap, got \(result.outcome)")
        return
    }
    #expect(trap.reason == "call depth limit exceeded")
    #expect(trap.line == 1)
}

@Test func unboundedAllocationStopsAtTheMemoryLimit() {
    let source = "var values = [1]\nwhile true { values.append(1) }"
    let result = runProgram(source: source, limits: ResourceLimits(maximumHeapBytes: 1 << 20))
    guard case .trapped(let trap) = result.outcome else {
        Issue.record("expected a trap, got \(result.outcome)")
        return
    }
    #expect(trap.reason == "memory limit exceeded")
}

@Test func unboundedStringGrowthStopsAtTheMemoryLimit() {
    let source = "var text = \"xxxxxxxxxxxxxxxx\"\nwhile true { text = text + text }"
    let result = runProgram(source: source, limits: ResourceLimits(maximumHeapBytes: 1 << 20))
    guard case .trapped(let trap) = result.outcome else {
        Issue.record("expected a trap, got \(result.outcome)")
        return
    }
    #expect(trap.reason == "memory limit exceeded")
}

@Test func enormousOperatorChainIsRejectedInsteadOfOverflowingTheStack() {
    let source = "print(" + Array(repeating: "1", count: 200_000).joined(separator: " + ") + ")"
    guard case .rejected = runProgram(source: source).outcome else {
        Issue.record("expected a diagnostic")
        return
    }
}

@Test func deeplyNestedParenthesesAreRejectedInsteadOfOverflowingTheStack() {
    let depth = 100_000
    let source = "print(" + String(repeating: "(", count: depth) + "1" + String(repeating: ")", count: depth) + ")"
    guard case .rejected = runProgram(source: source).outcome else {
        Issue.record("expected a diagnostic")
        return
    }
}

@Test func enormousPostfixChainIsRejectedInsteadOfOverflowingTheStack() {
    let source = "var value = 1\nprint(value" + String(repeating: ".next", count: 200_000) + ")"
    guard case .rejected = runProgram(source: source).outcome else {
        Issue.record("expected a diagnostic")
        return
    }
}

@Test func enormousUnwrapChainIsRejectedInsteadOfOverflowingTheStack() {
    let source = "let value: Int? = 1\nprint(value" + String(repeating: "!", count: 200_000) + ")"
    guard case .rejected = runProgram(source: source).outcome else {
        Issue.record("expected a diagnostic")
        return
    }
}

@Test func enormousBlockNestingIsRejectedInsteadOfOverflowingTheStack() {
    let depth = 100_000
    let source = String(repeating: "if true { ", count: depth) + "print(1)" + String(repeating: " }", count: depth)
    guard case .rejected = runProgram(source: source).outcome else {
        Issue.record("expected a diagnostic")
        return
    }
}

@Test func diagnosticsFromSeveralStatementsAreAllReported() {
    let result = runProgram(source: "let a = missing\nlet b = alsoMissing\nprint(a.count)")
    guard case .rejected(let diagnostics) = result.outcome else {
        Issue.record("expected diagnostics")
        return
    }
    #expect(diagnostics.map(\.line) == [1, 2])
    #expect(diagnostics.allSatisfy { $0.code == .unknownName })
}

@Test func syntaxErrorsAreDiagnosedWithALine() {
    guard case .rejected(let diagnostics) = runProgram(source: "let = 3").outcome else {
        Issue.record("expected diagnostics")
        return
    }
    #expect(diagnostics.first?.code == .syntaxError)
    #expect(diagnostics.first?.line == 1)
}
