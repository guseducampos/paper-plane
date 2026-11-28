@testable import Engine
import EngineBytecode
@testable import EngineVM
import Testing

private let countedPrograms: [(name: String, source: String)] = [
    ("for over an array", """
    let values = [3, 1, 4, 1, 5, 9, 2, 6]
    var total = 0
    for value in values {
        if value > 3 {
            total += value
        } else {
            total -= 1
        }
    }
    for _ in [Int]() {
        total += 100
    }
    print(total)
    """),
    ("for over a range with compound assignments", """
    var total = 0
    var other = 10
    for index in 0..<200 {
        total += 7
        other -= 3
        if index % 3 == 0 {
            total += index
        }
    }
    for index in 0...5 {
        total += index
    }
    print(total, other)
    """),
    ("while loops and conditions", """
    var count = 0
    var steps = 0
    while count < 50 {
        count += 1
        if !(count == 25) {
            steps += 2
        }
        if count != 40 {
            steps -= 1
        }
    }
    repeat {
        count -= 5
    } while count > 0
    print(count, steps)
    """),
    ("recursion and calls", """
    func fibonacci(_ n: Int) -> Int {
        n < 2 ? n : fibonacci(n - 1) + fibonacci(n - 2)
    }
    func countDown(_ n: Int) -> Int {
        guard n > 0 else { return 0 }
        return 1 + countDown(n - 1)
    }
    print(fibonacci(15), countDown(40))
    """),
    ("objects and fields", """
    final class Counter {
        var value = 0
        var limit = 30
    }
    let counters = [Counter(), Counter(), Counter()]
    for round in 0..<20 {
        for counter in counters {
            counter.value += 1
            if counter.value >= counter.limit {
                counter.value -= counter.limit
            }
            if round < 10 {
                counter.limit -= 1
            }
        }
    }
    print(counters.map { $0.value })
    """),
    ("nested loops over arrays of structs", """
    struct Item {
        var price: Int
        var count: Int
    }
    var items = [Item(price: 3, count: 2), Item(price: 5, count: 1), Item(price: 1, count: 9)]
    var spent = 0
    for _ in 0..<10 {
        for item in items where item.count > 1 {
            spent += item.price * item.count
        }
        items[0].count += 1
    }
    print(spent)
    """),
]

private let recordedAtRoundFortyEightsHead: [String: (steps: Int, output: String)] = [
    "for over an array": (8, "20\n"),
    "for over a range with compound assignments": (204, "8048 -590\n"),
    "while loops and conditions": (59, "0 49\n"),
    "recursion and calls": (2014, "610 40\n"),
    "objects and fields": (85, "[0, 0, 0]\n"),
    "nested loops over arrays of structs": (39, "285\n"),
]

private func compiledProgram(_ source: String) -> Program? {
    guard case .compiled(let compiled) = compileProgram(source: source) else { return nil }
    return compiled.program
}

private func stepsUsed(by source: String) -> (steps: Int, output: String)? {
    guard case .compiled(let compiled) = compileProgram(source: source) else { return nil }
    let machine = Machine(program: compiled.program)
    defer { machine.releaseAllValues() }
    guard machine.run() == .completed else { return nil }
    return (machine.stepsUsed, machine.takeOutput())
}

@Test(arguments: countedPrograms.map(\.name))
func fusedInstructionsChargeTheSameSteps(name: String) throws {
    let source = try #require(countedPrograms.first { $0.name == name }?.source)
    let (steps, output) = try #require(stepsUsed(by: source))
    let recorded = try #require(recordedAtRoundFortyEightsHead[name])
    #expect(steps == recorded.steps, "\(name) used \(steps) steps")
    #expect(output == recorded.output)
}

private let stoppedPrograms: [(name: String, source: String, steps: Int)] = [
    ("for over an array", """
    var seen = 0
    for value in [1, 2, 3, 4, 5, 6, 7, 8, 9] {
        seen += value
        print(seen)
    }
    """, 4),
    ("compound assignments in a range", """
    var total = 0
    for index in 0..<100 {
        total += 3
        if index > 2 {
            print(total)
        }
    }
    """, 6),
    ("while with negated and equality conditions", """
    var count = 0
    while !(count == 1000) {
        count += 1
        if count != 3 {
            print(count)
        }
    }
    """, 5),
]

private let stopsAtRoundFortyEightsHead: [String: (line: Int, output: String)] = [
    "for over an array": (2, "1\n3\n6\n10\n"),
    "compound assignments in a range": (3, "12\n15\n18\n"),
    "while with negated and equality conditions": (2, "1\n2\n4\n5\n"),
]

@Test(arguments: stoppedPrograms.map(\.name), [1, 3, Int.max])
func theStepLimitStopsFusedLoopsWhereItDid(name: String, stepQuantum: Int) throws {
    let program = try #require(stoppedPrograms.first { $0.name == name })
    let result = runProgram(source: program.source, limits: ResourceLimits(maximumSteps: program.steps), stepQuantum: stepQuantum)
    guard case .trapped(let trap) = result.outcome else {
        Issue.record("\(name) did not stop: \(result.outcome)")
        return
    }
    let recorded = try #require(stopsAtRoundFortyEightsHead[name])
    #expect(trap.reason == "step limit exceeded")
    #expect(trap.line == recorded.line)
    #expect(result.output == recorded.output)
}

private let trappingPrograms: [(name: String, source: String)] = [
    ("local plus one at the top", """
    var value = Int.max - 2
    for _ in 0..<5 {
        value += 1
        print(value)
    }
    """),
    ("local minus one at the bottom", """
    var value = Int.min + 1
    while true {
        value -= 1
        print(value)
    }
    """),
    ("struct field plus the widest immediate", """
    struct Box {
        var amount: Int
    }
    var box = Box(amount: Int.max - 70000)
    for _ in 0..<5 {
        box.amount += 32767
        print(box.amount)
    }
    """),
    ("class field minus the narrowest immediate", """
    final class Box {
        var amount = Int.min + 70000
    }
    let box = Box()
    for _ in 0..<5 {
        box.amount -= 32768
        print(box.amount)
    }
    """),
    ("past the immediate range", """
    var value = Int.max - 100000
    for _ in 0..<5 {
        value += 32768
        print(value)
    }
    """),
    ("minus past the immediate range", """
    var value = Int.min + 100000
    for _ in 0..<5 {
        value -= 32769
        print(value)
    }
    """),
    ("negative immediate", """
    var value = Int.min + 70000
    for _ in 0..<5 {
        value += -32768
        print(value)
    }
    """),
    ("compared and stepped array loop", """
    let values = [5, Int.max]
    var index = 0
    for value in values {
        if value > index {
            index = value
            index += 1
            print(index)
        }
    }
    """),
]

private let trapsAtRoundFortyEightsHead: [String: (line: Int, column: Int, output: String)] = [
    "local plus one at the top": (3, 5, "9223372036854775806\n9223372036854775807\n"),
    "local minus one at the bottom": (3, 5, "-9223372036854775808\n"),
    "struct field plus the widest immediate": (6, 9, "9223372036854738574\n9223372036854771341\n"),
    "class field minus the narrowest immediate": (6, 9, "-9223372036854738576\n-9223372036854771344\n"),
    "past the immediate range": (3, 5, "9223372036854708575\n9223372036854741343\n9223372036854774111\n"),
    "minus past the immediate range": (3, 5, "-9223372036854708577\n-9223372036854741346\n-9223372036854774115\n"),
    "negative immediate": (3, 5, "-9223372036854738576\n-9223372036854771344\n"),
    "compared and stepped array loop": (6, 9, "6\n"),
]

@Test(arguments: trappingPrograms.map(\.name), [1, Int.max])
func fusedFormsTrapWhereTheUnfusedOnesDid(name: String, stepQuantum: Int) throws {
    let source = try #require(trappingPrograms.first { $0.name == name }?.source)
    let result = runProgram(source: source, stepQuantum: stepQuantum)
    guard case .trapped(let trap) = result.outcome else {
        Issue.record("\(name) did not trap: \(result.outcome)")
        return
    }
    let recorded = try #require(trapsAtRoundFortyEightsHead[name])
    #expect(trap.reason == "arithmetic overflow")
    #expect(trap.line == recorded.line)
    #expect(trap.column == recorded.column)
    #expect(result.output == recorded.output)
}

@Test func anArrayLoopTooLongForAShortBranchChargesTheSameSteps() throws {
    let body = String(repeating: "    total = (total + value * 3 - 1) % 1000003\n", count: 12_000)
    let source = "var total = 0\nfor value in [4, 5, 6] {\n\(body)}\nprint(total)\n"
    let (steps, output) = try #require(stepsUsed(by: source))
    #expect(steps == 3)
    var expected = 0
    for value in [4, 5, 6] {
        for _ in 0..<12_000 {
            expected = (expected + value * 3 - 1) % 1000003
        }
    }
    #expect(output == "\(expected)\n")
}

@Test func orderedConditionsJumpOverLongBodies() throws {
    let body = String(repeating: "        total = (total + value * 3 - 1) % 1000003\n", count: 12_000)
    let source = """
    var total = 0
    var skipped = 0
    for value in [4, 9, 2] {
        if value < 5 {
    \(body)    } else {
            skipped += value > 8 ? 100 : 1
        }
        while total > 1_000_000 {
            total -= 1
        }
    }
    print(total, skipped)
    func bonus(_ value: Int) -> Int {
        value > 8 ? 100 : 1
    }
    print(bonus(9), bonus(8))
    """
    let program = try #require(compiledProgram(source))
    let bonus = try #require(program.functions.first { $0.name == "bonus" })
    #expect(bonus.code.contains { $0.op == .jumpIfGreaterEqualInt })
    let far = try #require(program.functions.first { $0.code.count > Int(Int16.max) })
    #expect(!far.code.contains { $0.op == .jumpIfGreaterEqualInt || $0.op == .chargedJumpIfLessInt })
    let (_, output) = try #require(stepsUsed(by: source))
    var expected = 0
    var skipped = 0
    for value in [4, 9, 2] {
        if value < 5 {
            for _ in 0..<12_000 {
                expected = (expected + value * 3 - 1) % 1000003
            }
        } else {
            skipped += value > 8 ? 100 : 1
        }
        while expected > 1_000_000 {
            expected -= 1
        }
    }
    #expect(output == "\(expected) \(skipped)\n100 1\n")
}

@Test func aFunctionEmittedAgainWithoutFusionReportsEachDiagnosticOnce() throws {
    let body = String(repeating: "        total = (total + value * 3 - 1) % 1000003\n", count: 12_000)
    let source = """
    var total = 0
    for value in [4, 9, 2] {
        if value < 5 {
    \(body)    }
    }
    let tooLarge: Int = 99999999999999999999
    print(total, tooLarge)
    """
    guard case .rejected(let diagnostics) = compileProgram(source: source) else {
        Issue.record("the program compiled")
        return
    }
    #expect(diagnostics.count == 1)
    #expect(diagnostics.first?.item == "integer literal overflows Int")
    let valid = try #require(compiledProgram(source.replacingOccurrences(of: "99999999999999999999", with: "7")))
    let far = try #require(valid.functions.first { $0.code.count > Int(Int16.max) })
    #expect(!far.code.contains { $0.op == .jumpIfGreaterEqualInt || $0.op == .chargedJumpIfLessInt })
}

@Test func aFunctionEmittedAgainWithoutFusionKeepsOneCaptureLayoutPerClosure() throws {
    func source(lines: Int) -> String {
        let body = String(repeating: "        total = (total + value * 3 - 1) % 1000003\n", count: lines)
        return """
        var total = 0
        var calls: [() -> Int] = []
        for value in [4, 9, 2] {
            if value < 5 {
                calls.append { value + total }
        \(body)        calls.append { value * 2 }
            }
        }
        print(total, calls.map { $0() })
        """
    }
    let short = try #require(compiledProgram(source(lines: 10)))
    let long = try #require(compiledProgram(source(lines: 12_000)))
    let far = try #require(long.functions.first { $0.code.count > Int(Int16.max) })
    #expect(!far.code.contains { $0.op == .jumpIfGreaterEqualInt })
    #expect(short.functions.contains { $0.code.contains { $0.op == .jumpIfGreaterEqualInt } })
    #expect(long.captureLayouts.count == short.captureLayouts.count)
}

private func whileLoop(condition: String) -> String {
    """
    var index = 0
    var limit = 40
    var total = 0
    while \(condition) {
        index += 1
        if index == 20 {
            limit -= 5
            continue
        }
        total += index
        print(total)
    }
    var down = 30
    let floor = 3
    while down > floor {
        down -= 4
    }
    print(index, total, down)
    """
}

@Test(arguments: [3, 25, 35, 36, 1_000], [1, 3, Int.max])
func aWhileOverTwoLocalsStepsAndStopsAsTheUnfusedLoopDoes(maximumSteps: Int, stepQuantum: Int) {
    let fused = runProgram(source: whileLoop(condition: "index < limit"), limits: ResourceLimits(maximumSteps: maximumSteps), stepQuantum: stepQuantum)
    let unfused = runProgram(source: whileLoop(condition: "index < limit && true"), limits: ResourceLimits(maximumSteps: maximumSteps), stepQuantum: stepQuantum)
    #expect(fused.output == unfused.output)
    switch (fused.outcome, unfused.outcome) {
    case (.trapped(let first), .trapped(let second)):
        #expect(first.reason == second.reason)
        #expect(first.line == second.line)
        #expect(first.column == second.column)
    case (.completed, .completed):
        break
    default:
        Issue.record("fused \(fused.outcome), unfused \(unfused.outcome)")
    }
}

@Test(arguments: [1, 3, Int.max])
func anArrayLoopStoppedAtItsLastElementStopsAtItsTop(stepQuantum: Int) throws {
    let source = """
    var seen = 0
    for value in [1, 2, 3] {
        seen += value
        print(seen)
    }
    print("after")
    """
    let result = runProgram(source: source, limits: ResourceLimits(maximumSteps: 3), stepQuantum: stepQuantum)
    guard case .trapped(let trap) = result.outcome else {
        Issue.record("the loop did not stop: \(result.outcome)")
        return
    }
    #expect(trap.reason == "step limit exceeded")
    #expect(trap.line == 2)
    #expect(result.output == "1\n3\n6\n")
}
