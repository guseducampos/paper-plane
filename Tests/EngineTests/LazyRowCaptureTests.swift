@testable import Engine
import EngineBytecode
import EngineVM
import Foundation
import Testing

private let captureVersionArgument = 7

private func captureVersions(in node: ViewNode) -> [Int] {
    var found: [Int] = []
    func visit(_ node: ViewNode) {
        if node.api == lazyRowsViewAPI { found.append(node.int(captureVersionArgument) ?? -1) }
        for argument in node.arguments {
            switch argument {
            case .view(let child)?: visit(child)
            case .views(let children)?: children.forEach(visit)
            default: break
            }
        }
    }
    visit(node)
    return found
}

private func pressAction(in node: ViewNode) -> Int? {
    for argument in node.arguments {
        switch argument {
        case .action(let id)?: return id
        case .view(let child)?: if let found = pressAction(in: child) { return found }
        case .views(let children)?: for child in children { if let found = pressAction(in: child) { return found } }
        default: break
        }
    }
    return nil
}

private func capturingProgram(locals: String, row: String, fields: String = "", container: String = "ScrollView { LazyVStack { rows } }", extra: String = "") -> String {
    let rows = """
    ForEach(0..<100, id: \\.self) { number in
        Text(verbatim: "\\(number) \(row)")
    }
    """
    return """
    import SwiftUI

    \(extra)

    struct ContentView: View {
        @State private var counter = 0
        \(fields)

        var body: some View {
            \(locals)
            VStack {
                Button("Press") { counter += 1 }
                \(container.replacingOccurrences(of: "rows", with: rows))
            }
        }
    }
    """
}

private let capturedTypes = """
@Observable
final class Model {
    var count = 0
}

struct Payload {
    var number: Int
    var label: String
}

struct AlwaysEqualText: Equatable {
    var value: Int
    var label: String
    static func == (lhs: Self, rhs: Self) -> Bool { true }
}

struct AlwaysEqualPOD: Equatable {
    var value: Int
    static func == (lhs: Self, rhs: Self) -> Bool { true }
}

struct Mixed: Equatable {
    var number: Double
    var label: String
}

enum Choice {
    case first(Int)
    case second
}

struct Point: Equatable {
    var x: Double
    var y: Double
}

struct Segment: Equatable {
    var start: Point
    var end: Point
}

enum Corner: Equatable {
    case first(Point)
    case second(Point)
}

func chained(_ count: Int, seed: Int) -> () -> Void {
    var action: () -> Void = { _ = seed }
    for _ in 0..<count {
        let inner = action
        action = { inner() }
    }
    return action
}
"""

private let actionRow = """

struct ActionRow: View {
    let number: Int
    let action: () -> Void

    var body: some View {
        Button("Row \\(number)", action: action)
    }
}
"""

private func onAThreadWithAStackOf<Result: Sendable>(_ size: Int, _ work: @escaping @Sendable () throws -> Result) throws -> Result {
    let finished = DispatchSemaphore(value: 0)
    nonisolated(unsafe) var outcome: Swift.Result<Result, any Error>?
    let thread = Thread {
        outcome = Swift.Result { try work() }
        finished.signal()
    }
    thread.stackSize = size
    thread.start()
    finished.wait()
    return try #require(outcome).get()
}

private func versionsAfterTwoPresses(_ source: String) throws -> [[Int]] {
    guard case .compiled(let program) = compileProgram(source: source) else {
        Issue.record("rejected: \(runProgram(source: source).outcome)")
        throw CancellationError()
    }
    let session = ProgramSession(program, lazyRows: .onDemand)
    defer { #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0)) }
    guard case .rendered(let first) = session.outcome else {
        Issue.record("did not render: \(session.outcome)")
        throw CancellationError()
    }
    var versions = [captureVersions(in: first)]
    for _ in 0..<2 {
        let press = try #require(pressAction(in: first))
        guard case .rendered(let next) = session.perform(action: press) else {
            Issue.record("did not render after a press: \(session.outcome)")
            throw CancellationError()
        }
        versions.append(captureVersions(in: next))
    }
    return versions
}

@Suite struct LazyRowCaptureTests {
    @Test(arguments: [
        ("let tick = counter", "\\(tick)", true),
        ("let tick = counter * 0", "\\(tick)", false),
        ("", "\\(counter)", true),
        ("let label = String(repeating: \"x\", count: 40 + counter * 0)", "\\(label.count)", false),
        ("let label = String(repeating: \"x\", count: 40 + counter)", "\\(label.count)", true),
        ("let list = Array(repeating: 1, count: 8 + counter * 0)", "\\(list.count)", false),
        ("let list = [counter]", "\\(list.count)", true),
        ("let value = Double.nan + Double(counter * 0)", "\\(value.isNaN)", false),
        ("let value = counter % 2 == 0 ? 0.0 : -0.0", "\\(value == 0)", true),
        ("let maybe: Int? = counter", "\\(maybe ?? 0)", true),
        ("let maybe: Int? = counter >= 0 ? 3 : nil", "\\(maybe ?? 0)", false),
        ("let choice = Choice.first(counter)", "\\(choice)", true),
        ("let choice = Choice.first(counter * 0)", "\\(choice)", false),
        ("let payload = Payload(number: counter, label: \"x\")", "\\(payload.number)", true),
        ("let payload = Payload(number: 1, label: String(repeating: \"x\", count: 40 + counter * 0))", "\\(payload.number)", false),
        ("let equal = AlwaysEqualText(value: counter, label: \"x\")", "\\(equal.value)", false),
        ("let equal = AlwaysEqualPOD(value: counter)", "\\(equal.value)", true),
        ("let mixed = Mixed(number: Double.nan, label: String(repeating: \"x\", count: 40 + counter * 0))", "\\(mixed.label.count)", true),
        ("let mixed = Mixed(number: counter % 2 == 0 ? 0.0 : -0.0, label: \"x\")", "\\(mixed.label.count)", false),
        ("let payloads = [Payload(number: 1, label: \"x\")]", "\\(payloads.count)", false),
        ("let payloads = [Payload(number: counter, label: \"x\")]", "\\(payloads.count)", true),
        ("let object = model", "\\(object.count)", false),
        ("let object = Model()", "\\(object.count)", true),
        ("let names: Set<String> = counter % 2 == 0 ? [\"a\", \"b\", \"c\"] : [\"c\", \"b\", \"a\"]", "\\(names.count)", false),
        ("let names: Set<String> = counter % 2 == 0 ? [\"a\", \"b\"] : [\"a\", \"c\"]", "\\(names.count)", true),
        ("let table = [\"a\": counter * 0, \"b\": 2]", "\\(table.count)", false),
        ("let table = [\"a\": counter, \"b\": 2]", "\\(table.count)", true),
        ("let segment = Segment(start: Point(x: 0, y: 0), end: Point(x: counter % 2 == 0 ? 0.0 : -0.0, y: 0))", "\\(segment.start.x)", true),
        ("let corner = Corner.second(Point(x: counter % 2 == 0 ? 0.0 : -0.0, y: 0))", "\\(corner == .first(Point(x: 1, y: 1)))", true),
        ("let maybe: Segment? = Segment(start: Point(x: 0, y: 0), end: Point(x: counter % 2 == 0 ? 0.0 : -0.0, y: 0))", "\\(maybe?.start.x ?? 0)", true),
        ("let list = Array(repeating: 1, count: 5_000 + counter * 0)\nlet tick = counter", "\\(list.count) \\(tick)", true),
        ("let actions: [() -> Void] = (0..<5_000).map { number in { _ = number } }\nlet tick = counter", "\\(actions.count) \\(tick)", true),
        ("let tick = counter\nlet actions: [() -> Void] = (0..<5_000).map { number in { _ = number } }", "\\(actions.count) \\(tick)", true),
        ("let actions = [chained(4_000, seed: 0)]\nlet tick = counter", "\\(actions.count) \\(tick)", true),
        ("let tick = counter\nlet actions = [chained(4_000, seed: 0)]", "\\(actions.count) \\(tick)", true),
        ("let last = counter\nlet actions: [() -> Void] = (0..<5_000).map { number in { _ = number } } + [{ _ = last }]", "\\(actions.count)", false),
        ("let actions = [chained(4_000, seed: counter)]", "\\(actions.count)", false),
    ] as [(String, String, Bool)])
    func aRowClosureCaptureChangesTheVersionExactlyWhenItsValueChanges(locals: String, row: String, changes: Bool) throws {
        let source = capturingProgram(locals: locals, row: row, fields: "@State private var model = Model()", extra: capturedTypes)
        let versions = try versionsAfterTwoPresses(source)
        #expect(versions == (changes ? [[0], [1], [2]] : [[0], [0], [0]]), "\(locals)")
    }

    @Test(arguments: [
        ("let base = counter\nlet action: () -> Void = { _ = base }", true),
        ("let base = counter * 0\nlet action: () -> Void = { _ = base }", false),
        ("let action: () -> Void = counter % 2 == 0 ? { _ = 1 } : { _ = 2 }", true),
        ("let action: () -> Void = { counter += 1 }", true),
        ("let equal = AlwaysEqualText(value: counter, label: \"x\")\nlet action: () -> Void = { _ = equal }", false),
        ("let mixed = Mixed(number: counter % 2 == 0 ? 0.0 : -0.0, label: \"x\")\nlet action: () -> Void = { _ = mixed }", false),
        ("let actions: [() -> Void] = [{ _ = counter }]\nlet action: () -> Void = { _ = actions }", true),
    ] as [(String, Bool)])
    func aCapturedClosureComparesItsFunctionAndWhatItCaptures(locals: String, changes: Bool) throws {
        let extra = capturedTypes + actionRow
        let source = capturingProgram(locals: locals, row: "", extra: extra).replacingOccurrences(
            of: "Text(verbatim: \"\\(number) \")", with: "ActionRow(number: number, action: action)"
        )
        let versions = try versionsAfterTwoPresses(source)
        #expect(versions == (changes ? [[0], [1], [2]] : [[0], [0], [0]]), "\(locals)")
    }

    @Test(arguments: [false, true])
    func capturedTypesNestedThroughArraysCompileQuickly(throughAClosure: Bool) throws {
        var levels = "struct L0 { var v = 0 }\n"
        for level in 1...6 {
            let fields = (0..<32).map { "    var f\($0): [L\(level - 1)] = []" }.joined(separator: "\n")
            levels += "struct L\(level) {\n\(fields)\n}\n"
        }
        levels += actionRow
        var source = capturingProgram(locals: "let value = L6()", row: "\\(value.f0.count)", extra: levels)
        if throughAClosure {
            source = capturingProgram(locals: "let value = L6()\nlet action: () -> Void = { _ = value.f0.count }", row: "", extra: levels)
                .replacingOccurrences(of: "Text(verbatim: \"\\(number) \")", with: "ActionRow(number: number, action: action)")
        }
        let start = ContinuousClock.now
        let compiled = compileProgram(source: source)
        let elapsed = ContinuousClock.now - start
        guard case .compiled = compiled else {
            Issue.record("rejected: \(runProgram(source: source).outcome)")
            return
        }
        print("compiled 32-field types nested 6 deep through arrays in \(elapsed)")
        #expect(elapsed < .seconds(1))
        #expect(try versionsAfterTwoPresses(source) == [[0], [0], [0]])
    }

    @Test(arguments: [4_000, 40])
    func aLongChainOfCapturedClosuresRendersAndPressesWithinTheDepthLimit(links: Int) throws {
        let extra = actionRow + """

        func chained(_ count: Int, seed: Int) -> () -> Void {
            var action: () -> Void = { _ = seed }
            for _ in 0..<count {
                let inner = action
                action = { inner() }
            }
            return action
        }
        """
        let source = capturingProgram(locals: "let action = chained(\(links), seed: counter)", row: "", extra: extra)
            .replacingOccurrences(of: "Text(verbatim: \"\\(number) \")", with: "ActionRow(number: number, action: action)")
        let versions = try onAThreadWithAStackOf(512 * 1024) { try versionsAfterTwoPresses(source) }
        #expect(versions == (links > maximumComparedCaptureDepth ? [[0], [0], [0]] : [[0], [1], [2]]))
    }

    @Test func aCapturedSetOfLongStringsIsComparedWithinTheTextBudget() throws {
        let locals = """
        let base = String(repeating: "x", count: 1_500_000)
        let tags = Set((0..<64).map { base + String(counter % 2 == 0 ? $0 : 63 - $0) })
        """
        let source = capturingProgram(locals: locals, row: "\\(tags.count)")
        let start = ContinuousClock.now
        let versions = try versionsAfterTwoPresses(source)
        let elapsed = ContinuousClock.now - start
        print("two presses over a captured set of 64 strings of 1.5 MB in \(elapsed)")
        #expect(versions == [[0], [0], [0]])
        #expect(elapsed < .seconds(1))
    }

    @Test func aCapturedTextPastTheTextBudgetCountsAsUnchanged() throws {
        let source = capturingProgram(locals: "let label = String(repeating: \"x\", count: 1_500_000) + String(counter)", row: "\\(label.count)")
        #expect(try versionsAfterTwoPresses(source) == [[0], [0], [0]])
    }

    @Test func aCapturedValueNestedPastTheShapeDepthCountsAsUnchanged() throws {
        let levels = (1...12).map { level in
            level == 12 ? "struct S12 { var v: Int }" : "struct S\(level) { var s: S\(level + 1) }"
        }.joined(separator: "\n")
        let value = (1...11).reversed().reduce("S12(v: counter)") { inner, level in "S\(level)(s: \(inner))" }
        let source = capturingProgram(locals: "let nested = \(value)", row: "\\(nested.s.s.s.s.s.s.s.s.s.s.s.v)", extra: levels)
        #expect(try versionsAfterTwoPresses(source) == [[0], [0], [0]])
    }

    @Test func aRowReadingAnyStoredPropertyComparesAllOfSelf() throws {
        let source = capturingProgram(locals: "", row: "\\(title)", fields: "private let title = \"Title\"")
        #expect(try versionsAfterTwoPresses(source) == [[0], [1], [2]])
    }

    @Test func aRowReadingOnlyItsElementComparesNothing() throws {
        let source = capturingProgram(locals: "let tick = counter", row: "\\(number)")
        #expect(try versionsAfterTwoPresses(source) == [[0], [0], [0]])
    }

    @Test func aBindingReadInARowComparesItsValue() throws {
        let source = """
        import SwiftUI

        struct Rows: View {
            @Binding var value: Int

            var body: some View {
                ScrollView {
                    LazyVStack {
                        ForEach(0..<100, id: \\.self) { number in
                            Text(verbatim: "\\(number) \\(value)")
                        }
                    }
                }
            }
        }

        struct ContentView: View {
            @State private var counter = 0

            var body: some View {
                VStack {
                    Button("Press") { counter += 1 }
                    Rows(value: $counter)
                }
            }
        }
        """
        #expect(try versionsAfterTwoPresses(source) == [[0], [1], [2]])
    }

    @Test func aListRowClosureCarriesTheVersionToo() throws {
        let source = capturingProgram(locals: "let tick = counter", row: "\\(tick)", container: "List { rows }")
        #expect(try versionsAfterTwoPresses(source) == [[0], [1], [2]])
    }

    @Test func valueLinkRowsThatCaptureOnlyTheNavigationContextKeepTheirVersion() throws {
        let source = """
        import SwiftUI

        struct ContentView: View {
            @State private var counter = 0

            var body: some View {
                VStack(spacing: 0) {
                    Button("Counter \\(counter)") { counter += 1 }
                    NavigationStack {
                        List(0..<5000, id: \\.self) { number in
                            NavigationLink(value: number) {
                                Text("Row \\(number)")
                            }
                        }
                        .navigationDestination(for: Int.self) { number in
                            Text("Detail \\(number)")
                        }
                    }
                }
            }
        }
        """
        #expect(try versionsAfterTwoPresses(source) == [[0], [0], [0]])
    }

    @Test func aCapturedArrayTooLargeToCompareCountsAsUnchanged() throws {
        let source = capturingProgram(locals: "let list = Array(repeating: 1, count: 20_000) + [counter]", row: "\\(list.count)")
        #expect(try versionsAfterTwoPresses(source) == [[0], [0], [0]])
    }

    @Test func aTruncatedSnapshotIsReleasedWhenItsSiteLeavesTheTree() throws {
        let source = capturingProgram(
            locals: "let actions: [() -> Void] = (0..<5_000).map { number in { _ = number } }\nlet tick = counter",
            row: "\\(actions.count) \\(tick)",
            container: "if counter == 0 { ScrollView { LazyVStack { rows } } }"
        )
        #expect(try versionsAfterTwoPresses(source) == [[0], [], []])
    }

    @Test func aCapturedArrayThatKeepsItsStorageIsNotComparedElementByElement() throws {
        let source = capturingProgram(
            locals: "let numbers = self.numbers\nlet tick = counter", row: "\\(numbers.count) \\(tick)", fields: "private let numbers = Array(repeating: 1, count: 100_000)"
        )
        #expect(try versionsAfterTwoPresses(source) == [[0], [1], [2]])
    }
}
