import Engine
import EngineBytecode
import Foundation
import Testing

private func decodingProgram(_ setup: String, _ type: String) -> String {
    """
    import SwiftUI

    struct Node: Decodable {
        let children: [Node]
    }

    \(setup)
    do {
        let value = try JSONDecoder().decode(\(type).self, from: Data(text.utf8))
        _ = value
        print("decoded")
    } catch is DecodingError {
        print("DecodingError")
    } catch {
        print("other")
    }
    """
}

@Test(arguments: [
    ("let text = String(repeating: \"[\", count: 100_000) + String(repeating: \"]\", count: 100_000)", "[[Int]]"),
    ("let text = String(repeating: \"{\\\"children\\\": [\", count: 20_000) + String(repeating: \"]}\", count: 20_000)", "Node"),
    ("let text = String(repeating: \"{\\\"children\\\": [\", count: 500) + \"{\\\"children\\\": []}\" + String(repeating: \"]}\", count: 500)", "Node"),
    ("let text = \"[1e400, -1e400, 123456789012345678901234567890]\"", "[Double]"),
    ("let text = \"[123456789012345678901234567890]\"", "[Int]"),
    ("let text = \"[\\\"\\\\ud800\\\", \\\"\\\\udfff\\\\ud800\\\"]\"", "[String]"),
    ("let text = \"{\\\"a\\\": 1, \\\"a\\\": 2, \\\"a\\\": \\\"x\\\"}\"", "[String: Int]"),
    ("let text = \"\\u{FEFF}[1]\"", "[Int]"),
    ("let text = \"[\" + String(repeating: \"1,\", count: 100_000) + \"1]\"", "[Int]"),
])
func hostileJSONNeverCrashesTheHost(_ setup: String, _ type: String) {
    let start = ContinuousClock.now
    let result = runProgram(source: decodingProgram(setup, type))
    switch result.outcome {
    case .completed, .trapped:
        break
    case .rejected(let diagnostics):
        Issue.record("rejected: \(diagnostics)")
    }
    #expect(start.duration(to: .now) < .seconds(20), "decoding took \(start.duration(to: .now))")
}

@Test func aMillionElementArrayStopsAtTheMemoryLimit() {
    let source = """
    import SwiftUI

    let text = "[" + String(repeating: "1,", count: 1_000_000) + "1]"
    let numbers = try JSONDecoder().decode([Int].self, from: Data(text.utf8))
    print(numbers.count)
    """
    let result = runProgram(source: source, limits: ResourceLimits(maximumHeapBytes: 1 << 25))
    guard case .trapped(let trap) = result.outcome else {
        Issue.record("expected the memory limit, got \(result.outcome)")
        return
    }
    #expect(trap.reason == "memory limit exceeded")
}

@Test func decodingChargesStepsForTheWork() {
    let source = """
    import SwiftUI

    let text = "[" + String(repeating: "1,", count: 50_000) + "1]"
    for _ in 0..<1_000 {
        let numbers = try JSONDecoder().decode([Int].self, from: Data(text.utf8))
        print(numbers.count)
    }
    """
    let start = ContinuousClock.now
    let result = runProgram(source: source, limits: ResourceLimits(maximumSteps: 1_000_000))
    guard case .trapped(let trap) = result.outcome else {
        Issue.record("expected the step limit, got \(result.outcome)")
        return
    }
    #expect(trap.reason == "step limit exceeded")
    #expect(start.duration(to: .now) < .seconds(30))
}

@Test func decodedValuesLeaveNothingAllocated() {
    let source = """
    import SwiftUI

    struct Post: Decodable {
        let title: String
        let tags: [String]
        let counts: [String: Int]
        let author: Author?
    }

    struct Author: Decodable {
        let name: String
    }

    let posts = try JSONDecoder().decode([Post].self, from: Data("[{\\"title\\": \\"a\\", \\"tags\\": [\\"x\\"], \\"counts\\": {\\"k\\": 1}, \\"author\\": {\\"name\\": \\"n\\"}}]".utf8))
    print(posts.count)
    """
    #expect(measureLeaks(source: source) == LeakReport(liveObjects: 0, liveBytes: 0))
}

@Test(arguments: [(3_000_000, 1 << 26, "memory limit exceeded"), (4_500_000, 1 << 30, TrapReason.convertedTextTooLarge.message)])
func inputThatWouldCostTheHostMoreThanTheLimitIsRefusedBeforeDecoding(values: Int, heapBytes: Int, reason: String) {
    let source = """
    import SwiftUI

    let text = "[" + String(repeating: "0,", count: \(values)) + "0]"
    let numbers = try JSONDecoder().decode([Int].self, from: Data(text.utf8))
    print(numbers.count)
    """
    let start = ContinuousClock.now
    let result = runProgram(source: source, limits: ResourceLimits(maximumHeapBytes: heapBytes))
    guard case .trapped(let trap) = result.outcome else {
        Issue.record("expected the memory limit, got \(result.outcome)")
        return
    }
    #expect(trap.reason == reason)
    #expect(start.duration(to: .now) < .seconds(10), "the host decoded before refusing: \(start.duration(to: .now))")
}

@Test(arguments: [1, 3])
func aDecodePausedMidwayGivesTheSameOutputAndStopsAtTheSameStep(stepQuantum: Int) {
    let source = """
    import SwiftUI

    struct Row: Decodable {
        let id: Int
        let tags: [String]
    }

    let text = "[" + (0..<300).map { "{\\"id\\": \\($0), \\"tags\\": [\\"t\\"]}" }.joined(separator: ",") + "]"
    for round in 0..<400 {
        let rows = try JSONDecoder().decode([Row].self, from: Data(text.utf8))
        print(round, rows.count)
    }
    """
    let limits = ResourceLimits(maximumSteps: 400_000)
    let whole = runProgram(source: source, limits: limits)
    let sliced = runProgram(source: source, limits: limits, stepQuantum: stepQuantum)
    guard case .trapped(let wholeTrap) = whole.outcome, case .trapped(let slicedTrap) = sliced.outcome else {
        Issue.record("expected both to stop: \(whole.outcome) \(sliced.outcome)")
        return
    }
    #expect(wholeTrap.reason == "step limit exceeded")
    #expect(whole.output.split(separator: "\n").count == sliced.output.split(separator: "\n").count)
    #expect(whole.output == sliced.output)
    #expect(wholeTrap.reason == slicedTrap.reason)
    #expect(wholeTrap.line == slicedTrap.line)
}
