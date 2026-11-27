import Foundation
import Engine
import EngineVM
import Testing

private func trapReason(_ result: RunResult) -> String? {
    guard case .trapped(let trap) = result.outcome else { return nil }
    return trap.reason
}

@Test func anObserverThatCallsAMethodWritingItsPropertyStopsAtTheCallDepthLimit() {
    let source = """
    struct Counter {
        var value = 0 {
            didSet { bump() }
        }
        mutating func bump() {
            value += 1
        }
    }
    var counter = Counter()
    print("start")
    counter.value = 1
    """
    let start = ContinuousClock.now
    let limited = runProgram(source: source, limits: ResourceLimits(maximumCallDepth: 500))
    #expect(limited.output == "start\n")
    #expect(trapReason(limited) == "call depth limit exceeded")
    let unlimited = runProgram(source: source)
    #expect(trapReason(unlimited) == "call depth limit exceeded")
    #expect(start.duration(to: .now) < .seconds(20), "took \(start.duration(to: .now))")
}

@Test func anObservableClassWhoseDidSetWritesItsOwnPropertyStopsAtTheCallDepthLimit() {
    let source = """
    import SwiftUI

    @Observable
    final class Model {
        var value = 0 {
            didSet { value += 1 }
        }
    }
    let model = Model()
    model.value = 1
    """
    let result = runProgram(source: source, limits: ResourceLimits(maximumCallDepth: 500))
    #expect(trapReason(result) == "call depth limit exceeded")
}

@Test func appendingToAnArrayWithADidSetThatIgnoresTheOldValueDoesNotCopyTheArray() {
    let program = { (observer: String) in
        """
        final class Store {
            var items: [Int] = [] {
                \(observer)
            }
            var changes = 0
        }
        let store = Store()
        for index in 0..<10_000 {
            store.items.append(index)
        }
        print(store.items.count, store.changes)
        """
    }
    let limits = ResourceLimits(maximumSteps: 1_000_000)
    let start = ContinuousClock.now
    let simple = runProgram(source: program("didSet { changes += 1 }"), limits: limits)
    #expect(simple.output == "10000 10000\n", "\(simple.outcome)")
    let copying = runProgram(source: program("didSet { if oldValue.count < 0 { changes -= 1 }; changes += 1 }"), limits: limits)
    #expect(trapReason(copying) == "step limit exceeded")
    #expect(start.duration(to: .now) < .seconds(20), "took \(start.duration(to: .now))")
}

@Test func appendingToAStructPropertyWithADidSetThatIgnoresTheOldValueDoesNotCopyTheArray() {
    let source = """
    struct Log {
        var lines: [Int] = [] {
            didSet { count += 1 }
        }
        var count = 0
    }
    func run() {
        var log = Log()
        for index in 0..<10_000 {
            log.lines.append(index)
        }
        print(log.lines.count, log.count)
    }
    run()
    """
    let result = runProgram(source: source, limits: ResourceLimits(maximumSteps: 1_000_000))
    #expect(result.output == "10000 10000\n", "\(result.outcome)")
}

@Test func thousandsOfObservedPropertiesCompileAndRunQuickly() {
    let count = 2_000
    var source = "struct Wide {\n    var total = 0\n"
    for index in 0..<count {
        source += "    var p\(index) = 0 { didSet { total += p\(index) - oldValue } }\n"
    }
    source += "}\nvar wide = Wide()\n"
    for index in 0..<count {
        source += "wide.p\(index) = 1\n"
    }
    source += "print(wide.total)\n"
    let start = ContinuousClock.now
    let result = runProgram(source: source)
    #expect(result.output == "\(count)\n", "\(result.outcome)")
    #expect(start.duration(to: .now) < .seconds(30), "took \(start.duration(to: .now))")
}

@Test(arguments: [1, 2, 3])
func aPauseBetweenWillSetAndDidSetGivesTheSameRun(stepQuantum: Int) {
    let source = """
    final class Model {
        var value = 0 {
            willSet { print("will", value, newValue) }
            didSet { print("did", oldValue, value) }
        }
    }
    let model = Model()
    for index in 1...3 {
        model.value = index
    }
    """
    let whole = runProgram(source: source)
    let sliced = runProgram(source: source, stepQuantum: stepQuantum)
    #expect(whole.output == "will 0 1\ndid 0 1\nwill 1 2\ndid 1 2\nwill 2 3\ndid 2 3\n")
    #expect(sliced.output == whole.output)
}

@Test(arguments: [1, 2, 3])
func observersRunningWithAnErrorSetAsideGiveTheSameRunWhenPaused(stepQuantum: Int) throws {
    let url = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("Conformance/Accepted/structs/property-observers-with-an-error-pending.swift")
    let source = try String(contentsOf: url, encoding: .utf8)
    let whole = runProgram(source: source)
    let sliced = runProgram(source: source, stepQuantum: stepQuantum)
    #expect(whole.output.hasPrefix("check passed\ninner caught other true\ncaught 1 true\n"), "\(whole.outcome)")
    #expect(sliced.output == whole.output)
}
