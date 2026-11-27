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

@Test func aMillionElementArrayStopsAtTheValueLimitBeforeFoundationEncodesIt() {
    let source = """
    import SwiftUI

    let numbers = Array(0..<1_000_000)
    let data = try JSONEncoder().encode(numbers)
    print(data.count)
    """
    let start = ContinuousClock.now
    let result = runProgram(source: source)
    #expect(trapReason(result)?.contains("more than 5000 values") == true, "\(result.outcome)")
    #expect(start.duration(to: .now) < .seconds(10), "took \(start.duration(to: .now))")
}

@Test func valuesUpToTheLimitEncodeAndOneMoreStops() {
    let atTheLimit = runProgram(source: """
    import SwiftUI

    print(try JSONEncoder().encode(Array(0..<4_999)).count)
    """)
    #expect(atTheLimit.output == "23886\n", "\(atTheLimit.outcome)")
    let pastTheLimit = runProgram(source: """
    import SwiftUI

    print(try JSONEncoder().encode(Array(0..<5_000)).count)
    """)
    #expect(trapReason(pastTheLimit)?.contains("more than 5000 values") == true, "\(pastTheLimit.outcome)")
}

@Test func elementsThatWriteNothingToTheTapeStillCountTowardTheValueLimit() {
    let source = """
    import SwiftUI

    struct Empty: Encodable {}

    let items = Array(repeating: Empty(), count: 2_000_000)
    let data = try JSONEncoder().encode(items)
    print(data.count)
    """
    let start = ContinuousClock.now
    let result = runProgram(source: source)
    #expect(trapReason(result)?.contains("more than 5000 values") == true, "\(result.outcome)")
    #expect(start.duration(to: .now) < .seconds(10), "took \(start.duration(to: .now))")
}

@Test func stringsTheHostCopiesCountTowardTheMemoryLimitBeforeFoundationRuns() {
    let source = """
    import SwiftUI

    let words = Array(repeating: String(repeating: "a", count: 2_000), count: 2_000)
    print(words.count)
    let data = try JSONEncoder().encode(words)
    print(data.count)
    """
    let result = runProgram(source: source, limits: ResourceLimits(maximumHeapBytes: 12_000_000))
    #expect(result.output == "2000\n", "\(result.outcome)")
    #expect(trapReason(result) == "memory limit exceeded", "\(result.outcome)")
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

    let numbers = Array(0..<4_000)
    for _ in 0..<10_000 {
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

private func structChain(_ count: Int) -> String {
    var lines = ["import SwiftUI", "", "struct S\(count): Encodable {}"]
    for index in stride(from: count - 1, through: 0, by: -1) {
        lines.append("struct S\(index): Encodable {\n    var next = S\(index + 1)()\n}")
    }
    lines.append("do {\n    _ = try JSONEncoder().encode(S0())\n    print(\"ok\")\n} catch {\n    print(\"error\")\n}")
    return lines.joined(separator: "\n")
}

@Test func structsNestedInStructsWriteNoTapeEntriesYetEncodeOnTheLargeStack() {
    let result = runProgram(source: structChain(600))
    #expect(result.output == "error\n", "\(result.outcome)")
}

@Test func structsNestedInStructsPastTheEngineLimitStop() {
    let result = runProgram(source: structChain(1_100))
    #expect(trapReason(result)?.contains("more than 1024 deep") == true, "\(result.outcome)")
}

@Test func aCodableGenericStructIsReportedOnceForAllItsSpecializations() {
    let source = """
    import SwiftUI

    struct Page<Item: Decodable>: Codable {
        let items: [Item]
    }

    struct A: Codable { let x: Int }
    struct B: Codable { let y: Int }

    let a = try? JSONDecoder().decode(Page<A>.self, from: Data("{}".utf8))
    let b = try? JSONDecoder().decode(Page<B>.self, from: Data("{}".utf8))
    print(a == nil, b == nil)
    """
    guard case .rejected(let diagnostics) = runProgram(source: source).outcome else {
        Issue.record("expected a rejection")
        return
    }
    #expect(diagnostics.filter { $0.item == "Encodable or Codable on a generic type" }.count == 1, "\(diagnostics)")
}
