import Engine
import Foundation
import Testing

private func trapReason(_ result: RunResult) -> String? {
    guard case .trapped(let trap) = result.outcome else { return nil }
    return trap.reason
}

private func trapLine(_ result: RunResult) -> Int? {
    guard case .trapped(let trap) = result.outcome else { return nil }
    return trap.line
}

private let nodeDeclaration = """
import SwiftUI

struct Node: Encodable {
    let children: [Node]
}

func chain(_ depth: Int) -> Node {
    var node = Node(children: [])
    for _ in 0..<depth {
        node = Node(children: [node])
    }
    return node
}

"""

@Test func aMillionElementArrayStopsAtTheMemoryLimitBeforeFoundationEncodesIt() {
    let source = """
    import SwiftUI

    let numbers = Array(0..<1_000_000)
    let data = try JSONEncoder().encode(numbers)
    print(data.count)
    """
    let start = ContinuousClock.now
    let result = runProgram(source: source, limits: ResourceLimits(maximumHeapBytes: 1 << 26))
    #expect(trapReason(result) == "memory limit exceeded", "\(result.outcome)")
    #expect(start.duration(to: .now) < .seconds(10), "took \(start.duration(to: .now))")
}

@Test func aMillionElementArrayEncodesWithinTheDefaultLimits() {
    let source = """
    import SwiftUI

    let numbers = Array(0..<1_000_000)
    let data = try JSONEncoder().encode(numbers)
    print(data.count)
    """
    let start = ContinuousClock.now
    let result = runProgram(source: source)
    #expect(result.output == "6888891\n", "\(result.outcome)")
    #expect(start.duration(to: .now) < .seconds(20), "took \(start.duration(to: .now))")
}

@Test func elementsThatWriteNothingToTheTapeStillCountTowardTheMemoryLimit() {
    let source = """
    import SwiftUI

    struct Empty: Encodable {}

    let items = Array(repeating: Empty(), count: 2_000_000)
    let data = try JSONEncoder().encode(items)
    print(data.count)
    """
    let start = ContinuousClock.now
    let result = runProgram(source: source, limits: ResourceLimits(maximumHeapBytes: 1 << 27))
    #expect(trapReason(result) == "memory limit exceeded", "\(result.outcome)")
    #expect(start.duration(to: .now) < .seconds(10), "took \(start.duration(to: .now))")
}

@Test func encodedBytesCountTowardTheMemoryLimit() {
    let source = """
    import SwiftUI

    let text = String(repeating: "a", count: 3_000_000)
    print(text.count)
    let data = try JSONEncoder().encode([text])
    print(data.count)
    """
    let result = runProgram(source: source, limits: ResourceLimits(maximumHeapBytes: 20_000_000))
    #expect(result.output == "3000000\n")
    #expect(trapReason(result) == "memory limit exceeded", "\(result.outcome)")
}

@Test func encodingChargesStepsForTheWork() {
    let source = """
    import SwiftUI

    let numbers = Array(0..<50_000)
    for _ in 0..<1_000 {
        let data = try JSONEncoder().encode(numbers)
        print(data.count)
    }
    """
    let start = ContinuousClock.now
    let result = runProgram(source: source, limits: ResourceLimits(maximumSteps: 1_000_000))
    #expect(trapReason(result) == "step limit exceeded", "\(result.outcome)")
    #expect(start.duration(to: .now) < .seconds(30), "took \(start.duration(to: .now))")
}

@Test(arguments: [1, 3])
func anEncodePausedMidwayGivesTheSameOutputAndStopsAtTheSameStep(stepQuantum: Int) {
    let source = """
    import SwiftUI

    struct Row: Encodable {
        let id: Int
        let tags: [String]
        let score: Double?
    }

    let rows = (0..<300).map { Row(id: $0, tags: ["t\\($0)"], score: $0 % 2 == 0 ? nil : Double($0)) }
    let encoder = JSONEncoder()
    encoder.outputFormatting = .sortedKeys
    for round in 0..<400 {
        let data = try encoder.encode(rows)
        print(round, data.count)
    }
    """
    let limits = ResourceLimits(maximumSteps: 400_000)
    let whole = runProgram(source: source, limits: limits)
    let sliced = runProgram(source: source, limits: limits, stepQuantum: stepQuantum)
    #expect(trapReason(whole) == "step limit exceeded", "\(whole.outcome)")
    #expect(!whole.output.isEmpty)
    #expect(whole.output == sliced.output)
    #expect(trapReason(whole) == trapReason(sliced))
    #expect(trapLine(whole) == trapLine(sliced))
}

@Test func aValueNestedPastTheLimitStopsBeforeFoundationSeesIt() {
    let source = nodeDeclaration + """
    let data = try JSONEncoder().encode(chain(\(600)))
    print(data.count)
    """
    let start = ContinuousClock.now
    let result = runProgram(source: source)
    #expect(trapReason(result)?.contains("more than 1024 deep") == true, "\(result.outcome)")
    #expect(start.duration(to: .now) < .seconds(10), "took \(start.duration(to: .now))")
}

@Test func foundationRefusesNestingPastItsOwnLimitAndTheEngineStopsOnlyPastItsLarger() {
    let withinBoth = runProgram(source: nodeDeclaration + """
    print(try JSONEncoder().encode(chain(254)).count)
    """)
    #expect(withinBoth.output == "\(255 * 15)\n", "\(withinBoth.outcome)")
    let refusedByFoundation = runProgram(source: nodeDeclaration + """
    do {
        _ = try JSONEncoder().encode(chain(511))
    } catch EncodingError.invalidValue {
        print("invalidValue")
    }
    """)
    #expect(refusedByFoundation.output == "invalidValue\n", "\(refusedByFoundation.outcome)")
    let stoppedByTheEngine = runProgram(source: nodeDeclaration + """
    print(try JSONEncoder().encode(chain(512)).count)
    """)
    #expect(trapReason(stoppedByTheEngine)?.contains("more than 1024 deep") == true, "\(stoppedByTheEngine.outcome)")
}

@Test func aValueNestedDeeperThanTheCallDepthLimitStopsInTheVM() {
    let source = nodeDeclaration + """
    let data = try JSONEncoder().encode(chain(\(5_000)))
    print(data.count)
    """
    let result = runProgram(source: source, limits: ResourceLimits(maximumCallDepth: 1_000))
    #expect(trapReason(result) == "call depth limit exceeded", "\(result.outcome)")
}

@Test func encodedValuesLeaveNothingAllocated() {
    let source = nodeDeclaration + """
    struct Post: Encodable {
        let title: String
        let tags: [String]
        let counts: [String: Int]
        let author: String?
    }

    let posts = [Post(title: "a", tags: ["x"], counts: ["k": 1], author: nil), Post(title: "b", tags: [], counts: [:], author: "n")]
    print(try JSONEncoder().encode(posts).count)
    print(try JSONEncoder().encode(chain(20)).count)
    print((try? JSONEncoder().encode([Double.nan])) == nil)
    """
    #expect(measureLeaks(source: source) == LeakReport(liveObjects: 0, liveBytes: 0))
}

@Test func aTrapInsideAnEncodeLeavesNothingAllocated() {
    let source = nodeDeclaration + """
    print(try JSONEncoder().encode(chain(600)).count)
    """
    #expect(measureLeaks(source: source) == LeakReport(liveObjects: 0, liveBytes: 0))
}
