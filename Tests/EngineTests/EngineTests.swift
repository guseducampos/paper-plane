import Engine
import EngineBytecode
import EngineHarness
import EngineVM
import Foundation
import Synchronization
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
        .filter { systemVersionNeeded(by: $0).map { $0 <= .current } ?? true }
        .sorted { $0.path < $1.path }
}

private func systemVersionNeeded(by program: URL) -> SystemVersion? {
    let insideTheCorpus = program.pathComponents.drop { $0 != "Conformance" }
    guard let folder = insideTheCorpus.first(where: { $0.hasPrefix("System-") }) else { return nil }
    let parts = folder.dropFirst("System-".count).split(separator: ".").compactMap { Int($0) }
    guard parts.count == 2 else { return nil }
    return SystemVersion(parts[0], parts[1])
}

private func load(_ url: URL) throws -> String {
    try String(contentsOf: url, encoding: .utf8)
}

private let conformancePackages = repositoryRoot.appending(path: "Conformance/Packages")

private func packageInput(of source: String) throws -> ConformancePackageInput? {
    try ConformancePackages.input(for: source, packages: conformancePackages)
}

private func compileCorpusProgram(_ source: String) throws -> CompileResult {
    try packageInput(of: source).map { compileProgram(files: $0.files, resources: $0.resources) } ?? compileProgram(source: source)
}

private func runCorpusProgram(_ source: String, stepQuantum: Int = .max, capabilities: CapabilityAccess) throws -> RunResult {
    guard let input = try packageInput(of: source) else { return runProgram(source: source, stepQuantum: stepQuantum, capabilities: capabilities) }
    return runProgram(files: input.files, resources: input.resources, stepQuantum: stepQuantum, capabilities: capabilities)
}

private let programsWithReferenceCycles: Set<String> = ["self-referencing-closure.swift"]

@Test(arguments: corpusPrograms("Accepted").filter { !programsWithReferenceCycles.contains($0.lastPathComponent) })
func acceptedProgramsLeakNoHeapObjects(program: URL) throws {
    let source = try load(program)
    let report = try #require(try packageInput(of: source).map { measureLeaks(files: $0.files, resources: $0.resources) } ?? measureLeaks(source: source))
    #expect(report == LeakReport(liveObjects: 0, liveBytes: 0), "\(program.lastPathComponent)")
}

private func describe(_ outcome: RunOutcome) -> String {
    switch outcome {
    case .completed: "completed"
    case .trapped(let trap): "trapped on line \(trap.line): \(trap.reason)"
    case .rejected(let diagnostics): "rejected with \(diagnostics.count) diagnostics"
    }
}

private let capabilityFixtures: [String: String] = {
    let file = repositoryRoot.appending(path: "Conformance/capability-fixtures.json")
    guard let data = try? Data(contentsOf: file) else { return [:] }
    return (try? JSONDecoder().decode([String: String].self, from: data)) ?? [:]
}()

private let hostFixtures: [String: HostFixture] = {
    let file = repositoryRoot.appending(path: "Conformance/host-fixtures.json")
    guard let data = try? Data(contentsOf: file) else { return [:] }
    return (try? JSONDecoder().decode([String: HostFixture].self, from: data)) ?? [:]
}()

private func capabilities(for program: URL) -> CapabilityAccess {
    let relative = program.pathComponents.drop { $0 != "Conformance" }.dropFirst().joined(separator: "/")
    if let access = hostFixtures[relative]?.access() { return access }
    guard let fixture = capabilityFixtures[relative], let provider = FixedLocationProvider(fixture: fixture) else { return .none }
    return CapabilityAccess(location: .granted(provider))
}

@Test(arguments: corpusPrograms("Accepted") + corpusPrograms("Trapping"), [1, 3])
func pausingDoesNotChangeTheRun(program: URL, stepQuantum: Int) throws {
    let source = try load(program)
    let whole = try runCorpusProgram(source, capabilities: capabilities(for: program))
    let sliced = try runCorpusProgram(source, stepQuantum: stepQuantum, capabilities: capabilities(for: program))
    #expect(!describe(whole.outcome).hasPrefix("rejected"), "\(program.lastPathComponent) was rejected")
    #expect(whole.output == sliced.output, "\(program.lastPathComponent)")
    #expect(describe(whole.outcome) == describe(sliced.outcome), "\(program.lastPathComponent)")
}

@Test(arguments: [-1, 0, 1, 2])
func smallestStepQuantumsRunEachCallOnce(stepQuantum: Int) {
    let source = """
    func f() -> Int { print("f"); return 1 }
    let g = { () -> Int in print("g"); return 2 }
    print(f() + g() + f())
    """
    let limits = ResourceLimits(maximumSteps: 1000)
    let result = runProgram(source: source, limits: limits, stepQuantum: stepQuantum)
    #expect(describe(result.outcome) == "completed")
    #expect(result.output == "f\ng\nf\n4\n")
}

@Test(arguments: [-1, 0, 1, 3])
func stepLimitStopsAForLoopAtAnyStepQuantum(stepQuantum: Int) {
    let source = """
    func f() {}
    for _ in 0..<600 { f() }
    print("done")
    """
    let limits = ResourceLimits(maximumSteps: 1000)
    let result = runProgram(source: source, limits: limits, stepQuantum: stepQuantum)
    #expect(describe(result.outcome).contains("step limit"), "\(describe(result.outcome))")
    #expect(result.output.isEmpty)
}

@Test(arguments: ["f()", "g()"], [-1, 0, 1, 3, 4, 5])
func stepLimitStopsAtTheSamePointAtAnyStepQuantum(call: String, stepQuantum: Int) {
    let source = """
    func f() {}
    let g = {}
    var i = 0
    while true {
        print(i)
        \(call)
        \(call)
        i += 1
    }
    """
    let limits = ResourceLimits(maximumSteps: 100)
    let whole = runProgram(source: source, limits: limits)
    let sliced = runProgram(source: source, limits: limits, stepQuantum: stepQuantum)
    #expect(describe(whole.outcome).contains("step limit"), "\(describe(whole.outcome))")
    #expect(whole.output == sliced.output)
    #expect(describe(whole.outcome) == describe(sliced.outcome))
}

@Test(arguments: [-1, 0, 1, 3, Int.max])
func stepLimitStopsAProgramAtAnyStepQuantum(stepQuantum: Int) {
    let source = """
    func f() {}
    var i = 0
    while i < 600 { f(); i += 1 }
    print(i)
    """
    let limits = ResourceLimits(maximumSteps: 1000)
    let result = runProgram(source: source, limits: limits, stepQuantum: stepQuantum)
    #expect(describe(result.outcome).contains("step limit"), "\(describe(result.outcome))")
    #expect(result.output.isEmpty)
}

@Test(arguments: corpusPrograms("Rendered"))
func renderingARootViewLeavesNoHeapObjects(program: URL) throws {
    guard case .compiled(let compiled) = try compileCorpusProgram(try load(program)) else {
        Issue.record("\(program.lastPathComponent) was rejected")
        return
    }
    let result = evaluateRootView(compiled, lazyRows: .onDemand)
    guard case .rendered = result.outcome else {
        Issue.record("\(program.lastPathComponent) did not render")
        return
    }
    #expect(result.leftover == LeakReport(liveObjects: 0, liveBytes: 0), "\(program.lastPathComponent)")
}

@Test func aProgramWithoutContentViewHasNoRootView() throws {
    guard case .compiled(let compiled) = compileProgram(source: "print(1)") else {
        Issue.record("program was rejected")
        return
    }
    let result = evaluateRootView(compiled)
    guard case .noRootView = result.outcome else {
        Issue.record("expected no root view")
        return
    }
    #expect(result.output == "1\n")
}

@Test func aTrapWhileBuildingTheRootViewIsReported() throws {
    let source = """
    import SwiftUI

    func title() -> String {
        let names: [String] = []
        return names[0]
    }

    struct ContentView: View {
        var body: some View {
            Text(title())
        }
    }
    """
    guard case .compiled(let compiled) = compileProgram(source: source) else {
        Issue.record("program was rejected")
        return
    }
    let result = evaluateRootView(compiled)
    guard case .trapped(let trap) = result.outcome else {
        Issue.record("expected a trap")
        return
    }
    #expect(trap.line == 5)
    #expect(result.leftover == LeakReport(liveObjects: 0, liveBytes: 0))
}

@Test func theRootViewLimitsApplyToTheBody() throws {
    let source = """
    import SwiftUI

    func title() -> String {
        var total = 0
        while true { total = 1 }
        return "never"
    }

    struct ContentView: View {
        var body: some View {
            Text(title())
        }
    }
    """
    guard case .compiled(let compiled) = compileProgram(source: source) else {
        Issue.record("program was rejected")
        return
    }
    let result = evaluateRootView(compiled, limits: ResourceLimits(maximumSteps: 1000))
    guard case .trapped(let trap) = result.outcome else {
        Issue.record("expected a trap")
        return
    }
    #expect(trap.reason.contains("step limit"))
}

@Test(arguments: [Int.max, 1, 3])
func theStepLimitCoversTheProgramAndTheBodyTogether(stepQuantum: Int) throws {
    let source = """
    import SwiftUI

    func spin() {
        var i = 0
        while i < 900 { i += 1 }
    }

    spin()

    func title() -> String {
        spin()
        return "done"
    }

    struct ContentView: View {
        var body: some View {
            Text(title())
        }
    }
    """
    guard case .compiled(let compiled) = compileProgram(source: source) else {
        Issue.record("program was rejected")
        return
    }
    let limits = ResourceLimits(maximumSteps: 1000)
    let result = evaluateRootView(compiled, limits: limits, stepQuantum: stepQuantum)
    guard case .trapped(let trap) = result.outcome else {
        Issue.record("expected a trap")
        return
    }
    #expect(trap.reason.contains("step limit"))
}

@Test(arguments: [Int.max, 1, 3])
func aPausedBodyStillBuildsTheSameView(stepQuantum: Int) throws {
    let source = """
    import SwiftUI

    func title() -> String {
        var total = 0
        var i = 0
        while i < 20 {
            total += i
            i += 1
        }
        return String(total)
    }

    struct ContentView: View {
        var body: some View {
            VStack {
                Text(title())
                Text(title())
            }
        }
    }
    """
    guard case .compiled(let compiled) = compileProgram(source: source) else {
        Issue.record("program was rejected")
        return
    }
    let limits = ResourceLimits(maximumSteps: 2000)
    let result = evaluateRootView(compiled, limits: limits, stepQuantum: stepQuantum)
    guard case .rendered(let view) = result.outcome else {
        Issue.record("expected a view")
        return
    }
    let labels = view.arguments.compactMap { argument -> [ViewNode]? in
        if case .views(let children)? = argument { return children }
        return nil
    }.flatMap { $0 }.flatMap(\.arguments).compactMap { argument -> String? in
        if case .string(let value)? = argument { return value }
        return nil
    }
    #expect(labels == ["190", "190"])
    #expect(result.leftover == LeakReport(liveObjects: 0, liveBytes: 0))
}

@Test func aComputedViewIntegerOutOfRangeTraps() throws {
    let source = """
    import SwiftUI

    let huge = 9223372036854775807

    struct ContentView: View {
        var body: some View {
            Text("a").lineLimit(huge)
        }
    }
    """
    guard case .compiled(let compiled) = compileProgram(source: source) else {
        Issue.record("program was rejected")
        return
    }
    #expect(trapReason(evaluateRootView(compiled).outcome) != nil)
}

@Test(arguments: [
    "opacity(zero / zero)", "opacity(1.0 / zero)", "opacity(-1.0 / zero)", "opacity(1e300 + zero)", "opacity(-1e39 + zero)",
    "opacity(1000000001.0 + zero)", "frame(maxWidth: 1.0 / zero)", "frame(maxHeight: 1.0 / zero)",
])
func aComputedViewNumberOutOfRangeTraps(value: String) throws {
    let source = """
    import SwiftUI

    let zero = 0.0

    struct ContentView: View {
        var body: some View {
            Text("a").\(value)
        }
    }
    """
    guard case .compiled(let compiled) = compileProgram(source: source) else {
        Issue.record("program was rejected")
        return
    }
    let result = evaluateRootView(compiled)
    guard case .trapped(let trap) = result.outcome else {
        Issue.record("expected a trap")
        return
    }
    #expect(trap.line == 7)
    #expect(result.leftover == LeakReport(liveObjects: 0, liveBytes: 0))
}

private func session(_ source: String, limits: ResourceLimits = ResourceLimits(), eventSteps: Int = defaultEventSteps) -> ProgramSession? {
    guard case .compiled(let compiled) = compileProgram(source: source) else { return nil }
    return ProgramSession(compiled, limits: limits, eventSteps: eventSteps)
}

private func trapReason(_ outcome: ViewOutcome) -> String? {
    if case .trapped(let trap) = outcome { return trap.reason }
    return nil
}

private let scrollsWhileTheBodyRuns = [
    """
    import SwiftUI
    struct ContentView: View {
        var body: some View {
            ScrollViewReader { proxy in
                let target = ({ () -> Int in
                    proxy.scrollTo(5); return 5 })()
                ScrollView {
                    ForEach(0..<20, id: \\.self) { row in Text("Row \\(row) of \\(target)") }
                }
            }
        }
    }
    """,
    """
    import SwiftUI
    struct Runner {
        let step: () -> Int
        func run() -> Int { step() }
    }
    struct ContentView: View {
        var body: some View {
            ScrollViewReader { proxy in
                let target = Runner(step: { proxy.scrollTo(3); return 3 }).run()
                ScrollView {
                    ForEach(0..<20, id: \\.self) { row in Text("Row \\(row) of \\(target)") }
                }
            }
        }
    }
    """,
    """
    import SwiftUI
    struct ContentView: View {
        @State private var flag = true
        var body: some View {
            ScrollViewReader { proxy in
                let target = flag ? ({ () -> Int in proxy.scrollTo(2); return 2 })() : 0
                ScrollView {
                    ForEach(0..<20, id: \\.self) { row in Text("Row \\(row) \\(target)") }
                }
            }
        }
    }
    """,
]

@Test(arguments: scrollsWhileTheBodyRuns)
func scrollToWhileTheBodyRunsStopsWithATypedFailure(source: String) throws {
    let program = try #require(session(source))
    guard case .trapped(let trap) = program.outcome else {
        Issue.record("expected a trap, got \(program.outcome)")
        return
    }
    #expect(trap.cause == .scrollWhileTheBodyRuns)
    #expect(program.close() == LeakReport(liveObjects: 0, liveBytes: 0))
}

private let scrollsWhileTheRootBodyRuns = [
    """
    import SwiftUI
    @Observable final class Jumper {
        var jump: () -> Void = {}
        var armed = false
    }
    struct ContentView: View {
        @State private var jumper = Jumper()
        var body: some View {
            VStack {
                Text(jumper.armed ? fire() : "idle")
                ScrollViewReader { proxy in
                    ScrollView { ForEach(0..<50, id: \\.self) { row in Text("Row \\(row)") } }
                    Button("Arm") { jumper.jump = { proxy.scrollTo(40) }; jumper.armed = true }
                }
            }
        }
        func fire() -> String { jumper.jump(); return "fired" }
    }
    """,
    """
    import SwiftUI
    @Observable final class Jumper {
        var jump: () -> Void = {}
        var armed = false
    }
    struct Label: View {
        let title: String
        var body: some View { Text(title) }
    }
    struct ContentView: View {
        @State private var jumper = Jumper()
        var body: some View {
            VStack {
                Label(title: jumper.armed ? fire() : "idle")
                ScrollViewReader { proxy in
                    ScrollView { ForEach(0..<50, id: \\.self) { row in Text("Row \\(row)") } }
                    Button("Arm") { jumper.jump = { proxy.scrollTo(40) }; jumper.armed = true }
                }
            }
        }
        func fire() -> String { jumper.jump(); return "fired" }
    }
    """,
]

@Test(arguments: scrollsWhileTheRootBodyRuns)
func scrollToWhileTheRootBodyRunsStopsWithATypedFailure(source: String) throws {
    let program = try #require(session(source))
    #expect(program.failure == nil)
    program.perform(action: try #require(actionIDs(program.outcome).first))
    #expect(program.failure?.reason == .scrollWhileTheBodyRuns)
    #expect(program.close() == LeakReport(liveObjects: 0, liveBytes: 0))
}

@Test func viewTreeTrapsReportTheLineAndColumnOfTheView() throws {
    let nested = try #require(session("""
    import SwiftUI

    struct Inner: View {
        var body: some View {
            Button("Inner") { }
        }
    }

    struct ContentView: View {
        var body: some View {
            Button {
            } label: {
                Inner()
            }
        }
    }
    """))
    guard case .trapped(let trap) = nested.outcome else {
        Issue.record("expected a trap, got \(nested.outcome)")
        return
    }
    #expect(trap.cause == .nestedButton)
    #expect(trap.line == 5)
    #expect(trap.column == 9)
    #expect(nested.failure == ProgramFailure(reason: .nestedButton, line: 5, column: 9, message: TrapReason.nestedButton.message))
    #expect(nested.close() == LeakReport(liveObjects: 0, liveBytes: 0))

    let outOfRange = try #require(session("""
    import SwiftUI

    struct ContentView: View {
        @State private var value = 2_000_000_000

        var body: some View {
            VStack {
                Text("Steps")
                Stepper("Value", value: $value)
            }
        }
    }
    """))
    #expect(outOfRange.failure?.reason == .invalidViewArgument)
    #expect(outOfRange.failure?.line == 9)
    #expect(outOfRange.failure?.column == 13)
    #expect(outOfRange.close() == LeakReport(liveObjects: 0, liveBytes: 0))
}

@Test func aTrapInAnActionIsATypedFailureAndClosingIsNot() throws {
    let running = try #require(session("""
    import SwiftUI

    struct ContentView: View {
        @State private var items = [1, 2]

        var body: some View {
            Button("Break") {
                print(items[5])
            }
        }
    }
    """))
    #expect(running.failure == nil)
    let id = try #require(actionIDs(running.outcome).first)
    running.perform(action: id)
    #expect(running.failure == ProgramFailure(reason: .indexOutOfRange, line: 8, column: 19, message: TrapReason.indexOutOfRange.message))
    #expect(running.failure?.diagnosticText == "line 8, column 19: index out of range")
    _ = running.close()
    #expect(running.failure == nil)
}

@Test func aRunawayActionStopsAtTheEventLimit() throws {
    let program = """
    import SwiftUI

    struct ContentView: View {
        @State private var count = 0

        var body: some View {
            Button("Spin") {
                while true { count += 1 }
            }
        }
    }
    """
    let running = try #require(session(program, eventSteps: 1000))
    #expect(trapReason(running.perform(action: firstAction(running)))?.contains("step limit") == true)
    #expect(running.close() == LeakReport(liveObjects: 0, liveBytes: 0))
}

@Test func eachActionGetsAFullStepBudget() throws {
    let program = """
    import SwiftUI

    struct ContentView: View {
        @State private var count = 0

        var body: some View {
            Button("Spin \\(count)") {
                var i = 0
                while i < 400 { i += 1 }
                count += 1
            }
        }
    }
    """
    let running = try #require(session(program, eventSteps: 1000))
    for _ in 0..<20 {
        running.perform(action: firstAction(running))
    }
    #expect(trapReason(running.outcome) == nil)
    #expect(running.close() == LeakReport(liveObjects: 0, liveBytes: 0))
}

@Test func aTrapInAnActionLeavesTheSessionStopped() throws {
    let program = """
    import SwiftUI

    struct ContentView: View {
        @State private var items: [Int] = []

        var body: some View {
            Button("Crash") { items[3] = 1 }
        }
    }
    """
    let running = try #require(session(program))
    #expect(trapReason(running.perform(action: firstAction(running))) != nil)
    #expect(trapReason(running.perform(action: firstAction(running))) != nil)
    #expect(running.close() == LeakReport(liveObjects: 0, liveBytes: 0))
}

private let bindingProgram = """
import SwiftUI

struct ContentView: View {
    @State private var isOn = false
    @State private var name = ""

    var body: some View {
        VStack {
            Toggle("On", isOn: $isOn)
            TextField("Name", text: $name)
            Text(name)
        }
    }
}
"""

private func bindings(_ outcome: ViewOutcome) -> [ViewArgument] {
    guard case .rendered(let root) = outcome else { return [] }
    var found: [ViewArgument] = []
    func visit(_ node: ViewNode) {
        for argument in node.arguments {
            switch argument {
            case .boolBinding?, .stringBinding?, .intBinding?, .doubleBinding?: found.append(argument!)
            case .view(let child)?: visit(child)
            case .views(let children)?: children.forEach(visit)
            default: break
            }
        }
    }
    visit(root)
    return found
}

private func bindingIDs(_ outcome: ViewOutcome) -> [Int] {
    bindings(outcome).compactMap { argument in
        switch argument {
        case .boolBinding(let id, _), .stringBinding(let id, _): id
        default: nil
        }
    }
}

private func bindingValues(_ outcome: ViewOutcome) -> [ViewArgument] {
    bindings(outcome).compactMap { argument in
        switch argument {
        case .boolBinding(_, let value): .bool(value)
        case .stringBinding(_, let value): .string(value)
        default: nil
        }
    }
}

@Test func bindingWritesReachTheState() throws {
    let running = try #require(session(bindingProgram))
    #expect(bindings(running.outcome) == [.boolBinding(0, false), .stringBinding(1, "")])
    running.write(binding: 0, .bool(true))
    running.write(binding: 1, .string("Ada"))
    #expect(bindings(running.outcome) == [.boolBinding(0, true), .stringBinding(1, "Ada")])
    #expect(trapReason(running.outcome) == nil)
    #expect(running.close() == LeakReport(liveObjects: 0, liveBytes: 0))
}

@Test func bindingWritesOfTheWrongKindOrIndexAreIgnored() throws {
    let running = try #require(session(bindingProgram))
    let before = running.outcome
    running.write(binding: 0, .string("not a bool"))
    running.write(binding: 1, .bool(true))
    running.write(binding: 1, .int(5))
    running.write(binding: 2, .bool(true))
    running.write(binding: -1, .bool(true))
    #expect(bindings(running.outcome) == bindings(before))
    #expect(trapReason(running.outcome) == nil)
    #expect(running.close() == LeakReport(liveObjects: 0, liveBytes: 0))
}

@Test func aWrittenNewlineReachesTheView() throws {
    let running = try #require(session(bindingProgram))
    let field = try #require(bindingIDs(running.outcome).last)
    running.write(binding: field, .string("a\nb"))
    #expect(bindingValues(running.outcome).last == .string("a\nb"))
    #expect(running.close() == LeakReport(liveObjects: 0, liveBytes: 0))
}

@Test func aHugeTextWriteStopsAtTheMemoryLimit() throws {
    let running = try #require(session(bindingProgram, limits: ResourceLimits(maximumHeapBytes: 1 << 20)))
    running.write(binding: 1, .string(String(repeating: "x", count: 4 << 20)))
    #expect(trapReason(running.outcome)?.contains("memory limit") == true)
    if case .trapped(let trap) = running.outcome {
        #expect(trap.line == 0)
    }
    running.write(binding: 0, .bool(true))
    #expect(trapReason(running.outcome)?.contains("memory limit") == true)
    #expect(running.close() == LeakReport(liveObjects: 0, liveBytes: 0))
}

@Test func aBindingToARemovedViewIsNotWritten() throws {
    let program = """
    import SwiftUI

    struct Field: View {
        @State private var text = ""

        var body: some View {
            TextField("Field", text: $text)
        }
    }

    struct ContentView: View {
        @State private var showsField = true

        var body: some View {
            VStack {
                Toggle("Show", isOn: $showsField)
                if showsField {
                    Field()
                }
            }
        }
    }
    """
    let running = try #require(session(program))
    running.write(binding: 1, .string("kept"))
    #expect(bindings(running.outcome) == [.boolBinding(0, true), .stringBinding(1, "kept")])
    running.write(binding: 0, .bool(false))
    #expect(bindings(running.outcome) == [.boolBinding(0, false)])
    running.write(binding: 1, .string("lost"))
    running.write(binding: 0, .bool(true))
    #expect(bindings(running.outcome) == [.boolBinding(0, true), .stringBinding(2, "")])
    running.write(binding: 1, .string("lost"))
    #expect(bindings(running.outcome) == [.boolBinding(0, true), .stringBinding(2, "")])
    #expect(running.close() == LeakReport(liveObjects: 0, liveBytes: 0))
}

@Test func aStaleBindingDoesNotWriteIntoAnotherView() throws {
    let program = """
    import SwiftUI

    struct Field: View {
        let label: String
        @State private var text = ""

        var body: some View {
            VStack {
                TextField(label, text: $text)
                Text(text)
            }
        }
    }

    struct ContentView: View {
        @State private var showsFirst = true

        var body: some View {
            VStack {
                Toggle("First", isOn: $showsFirst)
                if showsFirst {
                    Field(label: "First")
                }
                Field(label: "Second")
            }
        }
    }
    """
    let running = try #require(session(program))
    let first = try #require(bindingIDs(running.outcome).dropFirst().first)
    let toggle = try #require(bindingIDs(running.outcome).first)
    running.write(binding: toggle, .bool(false))
    running.write(binding: first, .string("stale"))
    #expect(bindingValues(running.outcome) == [.bool(false), .string("")])
    #expect(running.close() == LeakReport(liveObjects: 0, liveBytes: 0))
}

@Test func twoControlsOnOneStateGetTheirOwnBindings() throws {
    let program = """
    import SwiftUI

    struct ContentView: View {
        @State private var isOn = false

        var body: some View {
            VStack {
                Toggle("a", isOn: $isOn)
                Toggle("b", isOn: $isOn)
            }
        }
    }
    """
    let running = try #require(session(program))
    let ids = bindingIDs(running.outcome)
    #expect(ids.count == 2)
    #expect(Set(ids).count == 2)
    running.write(binding: try #require(ids.last), .bool(true))
    #expect(bindingValues(running.outcome) == [.bool(true), .bool(true)])
    #expect(bindingIDs(running.outcome) == ids)
    #expect(running.close() == LeakReport(liveObjects: 0, liveBytes: 0))
}

private let projectedBindingProgram = """
import SwiftUI

struct Level {
    var amount: Double
    var steps: Int
    var name: String
}

struct ContentView: View {
    @State private var levels = [Level(amount: 0.5, steps: 1, name: "a"), Level(amount: 0.25, steps: 2, name: "b")]

    var body: some View {
        VStack {
            Button("Remove") { levels.removeLast() }
            ForEach(levels.indices, id: \\.self) { index in
                Slider(value: $levels[index].amount)
                Stepper("Steps", value: $levels[index].steps, in: 0...10)
                TextField("Name", text: $levels[index].name)
            }
        }
    }
}
"""

private func allBindingIDs(_ outcome: ViewOutcome) -> [Int] {
    bindings(outcome).compactMap { argument in
        switch argument {
        case .boolBinding(let id, _), .stringBinding(let id, _), .intBinding(let id, _), .doubleBinding(let id, _): id
        default: nil
        }
    }
}

private func boundValues(_ outcome: ViewOutcome) -> [ViewArgument] {
    bindings(outcome).compactMap { argument in
        switch argument {
        case .boolBinding(_, let value): .bool(value)
        case .stringBinding(_, let value): .string(value)
        case .intBinding(_, let value): .int(value)
        case .doubleBinding(_, let value): .double(value)
        default: nil
        }
    }
}

@Test func projectedNumberBindingsWriteIntoTheirElement() throws {
    let running = try #require(session(projectedBindingProgram))
    let ids = allBindingIDs(running.outcome)
    #expect(ids.count == 6)
    #expect(Set(ids).count == 6)
    #expect(boundValues(running.outcome) == [.double(0.5), .int(1), .string("a"), .double(0.25), .int(2), .string("b")])
    running.write(binding: ids[3], .double(0.75))
    running.write(binding: ids[1], .int(5))
    running.write(binding: ids[5], .string("bee"))
    running.write(binding: ids[0], .int(3))
    #expect(boundValues(running.outcome) == [.double(0.5), .int(5), .string("a"), .double(0.75), .int(2), .string("bee")])
    #expect(allBindingIDs(running.outcome) == ids)
    #expect(trapReason(running.outcome) == nil)
    #expect(running.close() == LeakReport(liveObjects: 0, liveBytes: 0))
}

@Test func aProjectedBindingToARemovedElementIsNotWrittenAfterARender() throws {
    let running = try #require(session(projectedBindingProgram))
    let ids = allBindingIDs(running.outcome)
    running.perform(action: firstAction(running))
    #expect(boundValues(running.outcome) == [.double(0.5), .int(1), .string("a")])
    running.write(binding: ids[3], .double(0.75))
    #expect(trapReason(running.outcome) == nil)
    #expect(boundValues(running.outcome) == [.double(0.5), .int(1), .string("a")])
    #expect(running.close() == LeakReport(liveObjects: 0, liveBytes: 0))
}

@MainActor
@Test func aProjectedWriteQueuedBehindARemovalTrapsLikeSwift() async throws {
    let running = try #require(session(projectedBindingProgram))
    let ids = allBindingIDs(running.outcome)
    let outcome = await running.handle([.action(firstAction(running)), .write(ids[4], .int(7))])
    #expect(trapReason(outcome) == "index out of range")
    if case .trapped(let trap) = outcome {
        #expect(trap.line == 17)
    }
    #expect(running.close() == LeakReport(liveObjects: 0, liveBytes: 0))
}

@Test func aProjectedTextWriteStopsAtTheMemoryLimit() throws {
    let running = try #require(session(projectedBindingProgram, limits: ResourceLimits(maximumHeapBytes: 1 << 20)))
    let ids = allBindingIDs(running.outcome)
    running.write(binding: ids[2], .string(String(repeating: "x", count: 4 << 20)))
    #expect(trapReason(running.outcome)?.contains("memory limit") == true)
    #expect(running.close() == LeakReport(liveObjects: 0, liveBytes: 0))
}

@Test(arguments: [1, 3])
func aProjectedWriteAndItsRebuildSurvivePausing(stepQuantum: Int) throws {
    guard case .compiled(let compiled) = compileProgram(source: projectedBindingProgram) else {
        Issue.record("program was rejected")
        return
    }
    let whole = ProgramSession(compiled)
    let sliced = ProgramSession(compiled, stepQuantum: stepQuantum)
    for running in [whole, sliced] {
        let ids = allBindingIDs(running.outcome)
        running.write(binding: ids[4], .int(9))
        running.write(binding: ids[2], .string("z"))
    }
    #expect(bindings(sliced.outcome) == bindings(whole.outcome))
    #expect(boundValues(sliced.outcome) == [.double(0.5), .int(1), .string("z"), .double(0.25), .int(9), .string("b")])
    #expect(sliced.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    #expect(whole.close() == LeakReport(liveObjects: 0, liveBytes: 0))
}

@Test func constantBindingsIgnoreWrites() throws {
    let program = """
    import SwiftUI

    struct ContentView: View {
        @State private var taps = 0

        var body: some View {
            VStack {
                Toggle("On", isOn: .constant(true))
                TextField("Name", text: .constant("Ada"))
                Stepper("Count", value: .constant(taps), in: 0...10)
                Slider(value: .constant(0.5))
                Button("Tap") { taps += 1 }
            }
        }
    }
    """
    let running = try #require(session(program))
    let ids = allBindingIDs(running.outcome)
    #expect(Set(ids).count == 4)
    running.write(binding: ids[0], .bool(false))
    running.write(binding: ids[1], .string("Grace"))
    running.write(binding: ids[2], .int(4))
    running.write(binding: ids[3], .double(0.9))
    #expect(boundValues(running.outcome) == [.bool(true), .string("Ada"), .int(0), .double(0.5)])
    running.perform(action: firstAction(running))
    #expect(boundValues(running.outcome) == [.bool(true), .string("Ada"), .int(1), .double(0.5)])
    #expect(allBindingIDs(running.outcome) == ids)
    #expect(trapReason(running.outcome) == nil)
    #expect(running.close() == LeakReport(liveObjects: 0, liveBytes: 0))
}

@Test(arguments: [
    ("Row(item: $items[index])", 11),
    ("Toggle(\"Done\", isOn: $items[index].done)", 20),
])
func aBindingReadPastTheEndTraps(use: String, line: Int) throws {
    let program = """
    import SwiftUI

    struct Item {
        var done = false
    }

    struct Row: View {
        @Binding var item: Item

        var body: some View {
            Text("\\(item.done)")
        }
    }

    struct ContentView: View {
        @State private var items = [Item()]
        let index = 3

        var body: some View {
            \(use)
        }
    }
    """
    let running = try #require(session(program))
    #expect(trapReason(running.outcome) == "index out of range")
    if case .trapped(let trap) = running.outcome {
        #expect(trap.line == line)
    }
    #expect(running.close() == LeakReport(liveObjects: 0, liveBytes: 0))
}

@Test func aBindingThroughNestedArraysWritesOneElement() throws {
    let program = """
    import SwiftUI

    struct Task {
        var done = false
    }

    struct Group {
        var tasks: [Task]
    }

    struct ContentView: View {
        @State private var groups = [Group(tasks: [Task(), Task()]), Group(tasks: [Task()])]

        var body: some View {
            VStack {
                Toggle("A", isOn: $groups[0].tasks[1].done)
                Toggle("B", isOn: $groups[1].tasks[0].done)
                Text("\\(groups[0].tasks[0].done) \\(groups[0].tasks[1].done) \\(groups[1].tasks[0].done)")
            }
        }
    }
    """
    let running = try #require(session(program))
    let ids = allBindingIDs(running.outcome)
    running.write(binding: ids[0], .bool(true))
    #expect(boundValues(running.outcome) == [.bool(true), .bool(false)])
    running.write(binding: ids[1], .bool(true))
    #expect(boundValues(running.outcome) == [.bool(true), .bool(true)])
    #expect(running.close() == LeakReport(liveObjects: 0, liveBytes: 0))
}

@Test func aMissingBindingBoxTraps() {
    let main = handBuiltFunction("main", [Instruction(.ret)])
    let root = handBuiltFunction("rootView", [
        Instruction(.makeView, a: 0, b: 0, c: 1),
        Instruction(.extended, a: 0),
        Instruction(.ret, a: 1),
    ])
    let machine = Machine(program: handBuiltViewProgram([main, root], layout: ViewLayout(api: 0, arguments: [.boolBinding])))
    guard case .completed = machine.run() else {
        Issue.record("main did not complete")
        return
    }
    machine.beginCall(function: 1)
    guard case .completed = machine.run() else {
        Issue.record("the root view did not complete")
        return
    }
    _ = machine.takeViewResult()
    #expect(machine.viewTreeProblem == .invalidViewArgument)
    machine.releaseAllValues()
    #expect(machine.heapStatistics.liveObjects == 0)
}

@Test(arguments: [1, 3, 5])
func aProjectionWithAnOddPathLengthTraps(pathLength: Int) {
    let main = FunctionCode(
        name: "main",
        code: [
            Instruction(.newBox, a: 1, b: 4, c: 2),
            Instruction(.binding, a: 0, b: 1, c: 0),
            Instruction(.extended, a: BindingOperation.project.rawValue, b: UInt16(pathLength)),
            Instruction(.ret),
        ],
        positions: [0, 0, 0, 0],
        rawSlots: 6,
        refSlots: 2,
        captureRawStart: 0,
        captureRefStart: 0,
        selfClosureSlot: nil
    )
    let machine = Machine(program: Program(
        functions: [main],
        rawConstants: [],
        strings: [],
        descriptors: [],
        captureLayouts: [],
        entry: 0,
        globalRawSlots: 0,
        globalRefSlots: 0,
        globalVariables: 0,
        rootView: nil,
        viewLayouts: []
    ))
    guard case .trapped(let trap) = machine.run() else {
        Issue.record("a projection with a path of \(pathLength) offsets did not trap")
        return
    }
    #expect(trap.reason == .invalidViewArgument)
    machine.releaseAllValues()
    #expect(machine.heapStatistics.liveObjects == 0)
}

private func handBuiltFunction(_ name: String, _ code: [Instruction]) -> FunctionCode {
    FunctionCode(
        name: name,
        code: code,
        positions: code.map { _ in 0 },
        rawSlots: 1,
        refSlots: 2,
        captureRawStart: 0,
        captureRefStart: 0,
        selfClosureSlot: nil
    )
}

private func handBuiltViewProgram(_ functions: [FunctionCode], layout: ViewLayout) -> Program {
    Program(
        functions: functions,
        rawConstants: [],
        strings: [],
        descriptors: [],
        captureLayouts: [],
        entry: 0,
        globalRawSlots: 0,
        globalRefSlots: 0,
        globalVariables: 0,
        rootView: 1,
        viewLayouts: [layout]
    )
}

@Test func aStateBoxIsNeverReadAsAView() {
    func function(_ name: String, _ code: [Instruction]) -> FunctionCode {
        FunctionCode(
            name: name,
            code: code,
            positions: code.map { _ in 0 },
            rawSlots: 1,
            refSlots: 2,
            captureRawStart: 0,
            captureRefStart: 0,
            selfClosureSlot: nil
        )
    }
    let main = function("main", [Instruction(.ret)])
    let root = function("rootView", [
        Instruction(.newBox, a: 1, b: 1, c: 0),
        Instruction(.makeView, a: 0, b: 0, c: 1),
        Instruction(.extended, a: 0),
        Instruction(.ret, a: 1),
    ])
    let program = Program(
        functions: [main, root],
        rawConstants: [],
        strings: [],
        descriptors: [],
        captureLayouts: [],
        entry: 0,
        globalRawSlots: 0,
        globalRefSlots: 0,
        globalVariables: 0,
        rootView: 1,
        viewLayouts: [ViewLayout(api: 0, arguments: [.view])]
    )
    let machine = Machine(program: program)
    guard case .completed = machine.run() else {
        Issue.record("main did not complete")
        return
    }
    machine.beginCall(function: 1)
    guard case .completed = machine.run() else {
        Issue.record("the root view did not complete")
        return
    }
    _ = machine.takeViewResult()
    #expect(machine.viewTreeProblem == .invalidViewArgument)
    machine.releaseAllValues()
    #expect(machine.heapStatistics.liveObjects == 0)
}

@Test(arguments: [1, 3])
func aBindingWriteAndItsRebuildSurvivePausing(stepQuantum: Int) throws {
    guard case .compiled(let compiled) = compileProgram(source: bindingProgram) else {
        Issue.record("program was rejected")
        return
    }
    let whole = ProgramSession(compiled)
    let sliced = ProgramSession(compiled, stepQuantum: stepQuantum)
    for running in [whole, sliced] {
        running.write(binding: 1, .string("Grace"))
        running.write(binding: 0, .bool(true))
    }
    #expect(bindings(sliced.outcome) == bindings(whole.outcome))
    #expect(bindings(sliced.outcome) == [.boolBinding(0, true), .stringBinding(1, "Grace")])
    #expect(sliced.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    #expect(whole.close() == LeakReport(liveObjects: 0, liveBytes: 0))
}

private func texts(in root: ViewNode) -> [String] {
    var found: [String] = []
    func visit(_ node: ViewNode) {
        for argument in node.arguments {
            switch argument {
            case .string(let text)?: found.append(text)
            case .view(let child)?:
                if child.api == -1 {
                    found.append(child.arguments.map { argument -> String in
                        switch argument {
                        case .string(let text)?: text
                        case .int(let value)?: String(value)
                        default: ""
                        }
                    }.joined())
                } else {
                    visit(child)
                }
            case .views(let children)?: children.forEach(visit)
            default: break
            }
        }
    }
    visit(root)
    return found
}

private func firstAction(_ running: ProgramSession) -> Int {
    actionIDs(running.outcome).first ?? -1
}

private func actionIDs(_ outcome: ViewOutcome) -> [Int] {
    guard case .rendered(let root) = outcome else { return [] }
    var found: [Int] = []
    func visit(_ node: ViewNode) {
        for argument in node.arguments {
            switch argument {
            case .action(let id)?: found.append(id)
            case .view(let child)?: visit(child)
            case .views(let children)?: children.forEach(visit)
            default: break
            }
        }
    }
    visit(root)
    return found
}

@Test func theBranchesOfAnIfNeverShareAnAction() throws {
    let program = """
    import SwiftUI

    struct ContentView: View {
        @State private var flag = true

        var body: some View {
            VStack {
                if flag {
                    Button("A") { flag = false }
                } else {
                    Button("B") { print("B ran") }
                }
            }
        }
    }
    """
    let running = try #require(session(program))
    let first = try #require(actionIDs(running.outcome).first)
    running.perform(action: first)
    let second = try #require(actionIDs(running.outcome).first)
    #expect(second != first)
    running.perform(action: first)
    #expect(running.takeOutput() == "")
    #expect(running.close() == LeakReport(liveObjects: 0, liveBytes: 0))
}

@Test func aStaleActionDoesNotRunAnotherButton() throws {
    let program = """
    import SwiftUI

    struct ContentView: View {
        @State private var showsHide = true
        @State private var count = 0

        var body: some View {
            VStack {
                if showsHide {
                    Button("Hide") { showsHide = false }
                }
                Button("Count \\(count)") {
                    count += 1
                    print("counted", count)
                }
                if !showsHide {
                    Button("Show") { showsHide = true }
                }
            }
        }
    }
    """
    let running = try #require(session(program))
    let before = actionIDs(running.outcome)
    #expect(before.count == 2)
    let hide = try #require(before.first)
    let count = try #require(before.last)
    running.perform(action: hide)
    let after = actionIDs(running.outcome)
    #expect(after.count == 2)
    #expect(after.first == count)
    #expect(after.last != hide)
    running.perform(action: hide)
    #expect(running.takeOutput() == "")
    running.perform(action: count)
    #expect(running.takeOutput() == "counted 1\n")
    running.perform(action: try #require(after.last))
    let shownAgain = actionIDs(running.outcome)
    #expect(shownAgain.last == count)
    #expect(shownAgain.first != hide)
    #expect(running.close() == LeakReport(liveObjects: 0, liveBytes: 0))
}

@MainActor
final class MainActorFlag {
    var isFinished = false
}

struct MainThreadSample {
    let cpuTime: Duration
    let isBlocked: Bool

    init?(of thread: thread_act_t) {
        var info = thread_basic_info()
        var count = mach_msg_type_number_t(MemoryLayout<thread_basic_info>.size / MemoryLayout<integer_t>.size)
        let result = withUnsafeMutablePointer(to: &info) { pointer in
            pointer.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                thread_info(thread, thread_flavor_t(THREAD_BASIC_INFO), $0, &count)
            }
        }
        guard result == KERN_SUCCESS else { return nil }
        cpuTime = .seconds(Int64(info.user_time.seconds) + Int64(info.system_time.seconds))
            + .microseconds(Int64(info.user_time.microseconds) + Int64(info.system_time.microseconds))
        isBlocked = info.run_state == TH_STATE_WAITING || info.run_state == TH_STATE_UNINTERRUPTIBLE
    }
}

struct MainThreadHold {
    var isWatching = true
    var couldNotSample = false
    var isWaitingForAnAnswer = false
    var answers = 0
    var cpuTimeWhenAsked = Duration.zero
    var blockedSinceAsked = Duration.zero
    var wasBlockedAtTheLastSample = false
    var lastSample = ContinuousClock.now
    var longest = Duration.zero
}

let mainThreadSamplePeriodMicroseconds: UInt32 = 2_000

final class MainThreadWatch: Sendable {
    private let hold = Mutex(MainThreadHold())
    private let mainThread: thread_act_t

    @MainActor
    init() {
        mainThread = pthread_mach_thread_np(pthread_self())
        let sampler = Thread { [self] in
            while sampleAndAsk() {
                usleep(mainThreadSamplePeriodMicroseconds)
            }
        }
        sampler.qualityOfService = .userInteractive
        sampler.start()
    }

    var answers: Int {
        hold.withLock { $0.answers }
    }

    var couldNotSample: Bool {
        hold.withLock { $0.couldNotSample }
    }

    func forgetWhatWasMeasured() {
        hold.withLock { $0.longest = .zero }
    }

    func stop() -> Duration {
        hold.withLock {
            $0.isWatching = false
            return $0.longest
        }
    }

    private func sampleAndAsk() -> Bool {
        guard let sample = MainThreadSample(of: mainThread) else {
            hold.withLock {
                $0.couldNotSample = true
                $0.isWatching = false
            }
            return false
        }
        let now = ContinuousClock.now
        let next = hold.withLock { hold -> (keepsWatching: Bool, asks: Bool) in
            guard hold.isWatching else { return (false, false) }
            defer {
                hold.wasBlockedAtTheLastSample = sample.isBlocked && hold.isWaitingForAnAnswer
                hold.lastSample = now
            }
            guard hold.isWaitingForAnAnswer else {
                hold.isWaitingForAnAnswer = true
                hold.cpuTimeWhenAsked = sample.cpuTime
                hold.blockedSinceAsked = .zero
                return (true, true)
            }
            if sample.isBlocked, hold.wasBlockedAtTheLastSample {
                hold.blockedSinceAsked += now - hold.lastSample
            }
            hold.longest = max(hold.longest, hold.blockedSinceAsked + sample.cpuTime - hold.cpuTimeWhenAsked)
            return (true, false)
        }
        if next.asks {
            DispatchQueue.main.async { [self] in
                hold.withLock {
                    $0.isWaitingForAnAnswer = false
                    $0.answers += 1
                }
            }
        }
        return next.keepsWatching
    }
}

func blockTheCallingThread(for seconds: TimeInterval) {
    Thread.sleep(forTimeInterval: seconds)
}

@MainActor
func longestMainThreadGap(during work: () async -> Void) async -> Duration {
    let watch = MainThreadWatch()
    while watch.answers < 2, !watch.couldNotSample {
        try? await Task.sleep(for: .milliseconds(1))
    }
    watch.forgetWhatWasMeasured()
    await work()
    let longest = watch.stop()
    if watch.couldNotSample {
        Issue.record("the main thread could not be sampled, so nothing was measured")
    }
    return longest
}

let longGapLimit = Duration.milliseconds(40)

func cpuTimeOfTheCurrentThread() -> Duration {
    .nanoseconds(Int64(clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID)))
}

func compileCPUTime(_ source: String) -> (result: CompileResult, cpuTime: Duration) {
    let timed = compileProgramTimed(source: source)
    return (timed.result, timed.timings.cpuTime)
}

private let spinningProgram = """
import SwiftUI

func spin(_ count: Int) -> Int {
    var i = 0
    while i < count { i += 1 }
    return i
}

struct ContentView: View {
    @State private var count = 0
    @State private var cost = 0

    var body: some View {
        VStack {
            Button("Long \\(count)") {
                count += spin(3000000) - 2999999
            }
            Button("Short \\(count)") {
                count += spin(9000) - 8999
            }
            Button("Slow body") {
                cost = 3000000
            }
            Text("\\(spin(cost))")
        }
    }
}
"""

private func longSpinProgram(_ count: Int) -> String {
    """
    import SwiftUI

    func spin(_ count: Int) -> Int {
        var i = 0
        while i < count { i += 1 }
        return i
    }

    struct ContentView: View {
        @State private var count = 0

        var body: some View {
            Button("Long \\(count)") {
                count += spin(\(count)) - \(count - 1)
            }
        }
    }
    """
}

@MainActor
private func spinCount(lasting target: Duration) async -> Int? {
    let probeCount = 300_000
    guard let probe = session(longSpinProgram(probeCount)), let id = actionIDs(probe.outcome).first else { return nil }
    let start = ContinuousClock.now
    _ = await probe.handle([.action(id)])
    let elapsed = max(ContinuousClock.now - start, .microseconds(1))
    _ = probe.close()
    return max(probeCount, Int(Double(probeCount) * (target / elapsed)))
}

private func eventSteps(forSpinning count: Int) -> Int {
    max(defaultEventSteps, count * 4 + 1_000_000)
}

@MainActor
private func batchIsResting(_ running: ProgramSession) async -> Bool {
    let deadline = ContinuousClock.now + .seconds(10)
    while !running.isHandlingABatch, ContinuousClock.now < deadline {
        await Task.yield()
    }
    return running.isHandlingABatch
}

private let shortSpinningProgram = spinningProgram.replacingOccurrences(of: "spin(3000000) - 2999999", with: "spin(30000) - 29999")

private func renderedView(_ outcome: ViewOutcome) -> ViewNode? {
    if case .rendered(let view) = outcome { return view }
    return nil
}

@Suite(.serialized)
enum OneAtATimeOnTheMainActor {}

extension OneAtATimeOnTheMainActor {
@MainActor
@Suite(.serialized)
struct SessionCloseTests {
    @Test func closingASessionWhileItsBatchRestsReleasesEverythingOnceTheBatchEnds() async throws {
        let running = try #require(session(spinningProgram))
        let id = try #require(actionIDs(running.outcome).first)
        let batch = Task { await running.handle([.action(id)], slice: .zero) }
        try #require(await batchIsResting(running))
        #expect(await running.closeAfterTheBatch() == LeakReport(liveObjects: 0, liveBytes: 0))
        #expect(!running.isHandlingABatch)
        _ = await batch.value
    }
}
}

extension OneAtATimeOnTheMainActor {
@MainActor
@Suite(.serialized)
struct MainThreadTests {
    @Test func theGapMeasureCountsTimeTheMainThreadComputes() async {
        let gap = await longestMainThreadGap {
            let started = clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID)
            while clock_gettime_nsec_np(CLOCK_THREAD_CPUTIME_ID) - started < 120_000_000 {}
        }
        #expect(gap > .milliseconds(80), "120 ms of computing on the main thread measured as \(gap)")
    }

    @Test func theGapMeasureCountsTimeTheMainThreadIsBlocked() async {
        let gap = await longestMainThreadGap {
            blockTheCallingThread(for: 0.3)
        }
        #expect(gap > .milliseconds(80), "300 ms blocked on the main thread measured as \(gap)")
    }

    @Test func theGapMeasureLeavesOutTimeTheMainThreadIsFree() async {
        let gap = await longestMainThreadGap {
            try? await Task.sleep(for: .milliseconds(300))
        }
        #expect(gap < longGapLimit, "an idle main thread measured as held for \(gap)")
    }

    @Test func aLongActionLeavesTheMainThreadFree() async throws {
        let count = try #require(await spinCount(lasting: longGapLimit * 16))
        let running = try #require(session(longSpinProgram(count), eventSteps: eventSteps(forSpinning: count)))
        let id = try #require(actionIDs(running.outcome).first)
        var outcome = running.outcome
        let start = ContinuousClock.now
        let gap = await longestMainThreadGap {
            outcome = await running.handle([.action(id)])
        }
        #expect(ContinuousClock.now - start > longGapLimit * 2, "spinning \(count) times")
        #expect(gap < longGapLimit)
        guard case .rendered(let view) = outcome else {
            Issue.record("expected a view, spinning \(count) times: \(String(describing: outcome))")
            return
        }
        #expect(texts(in: view).first == "Long 1")
        #expect(running.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func pushingManyElementsThroughAProtocolRequirementLeavesTheMainThreadFree() async throws {
        let source = """
        import SwiftUI
        protocol Stack {
            var count: Int { get }
            mutating func push(_ value: Int)
        }
        struct ArrayStack: Stack {
            var items: [Int] = []
            var count: Int { items.count }
            mutating func push(_ value: Int) { items.append(value) }
        }
        func describe(_ stack: any Stack) -> String { "Count \\(stack.count)" }
        struct ContentView: View {
            @State private var stack = ArrayStack()
            var body: some View {
                Button(describe(stack)) {
                    var filled = stack
                    for index in 0..<200_000 { filled.push(index) }
                    stack = filled
                }
            }
        }
        """
        let running = try #require(session(source))
        let id = try #require(actionIDs(running.outcome).first)
        var outcome = running.outcome
        let gap = await longestMainThreadGap {
            outcome = await running.handle([.action(id)])
        }
        #expect(gap < longGapLimit)
        guard case .rendered(let view) = outcome else {
            Issue.record("expected a view, got \(outcome)")
            return
        }
        #expect(texts(in: view).first == "Count 200000")
        #expect(running.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func copiesOfAStateArrayOnEveryWriteStopAtTheEventBudgetWithoutStalling() async throws {
        let source = """
        import SwiftUI
        struct ContentView: View {
            @State private var items: [Int] = []
            @State private var copies: [[Int]] = []
            var body: some View {
                Button("Count \\(items.count)") {
                    for index in 0..<200_000 {
                        let before = items
                        items.append(index)
                        if before.count < 0 { copies.append(before) }
                    }
                }
            }
        }
        """
        let running = try #require(session(source, eventSteps: 2_000_000))
        let id = try #require(actionIDs(running.outcome).first)
        var outcome = running.outcome
        let gap = await longestMainThreadGap {
            outcome = await running.handle([.action(id)])
        }
        #expect(gap < longGapLimit)
        #expect(trapReason(outcome) == TrapReason.stepLimitExceeded.message, "\(outcome)")
        _ = running.close()
    }

    @Test func encodesAtTheValueLimitInOneActionLeaveTheMainThreadFree() async throws {
        let source = """
        import SwiftUI
        struct ContentView: View {
            @State private var total = 0
            var body: some View {
                Button("Total \\(total)") {
                    let numbers = Array(0..<4_500)
                    for _ in 0..<30 {
                        total += (try? JSONEncoder().encode(numbers))?.count ?? 0
                    }
                }
            }
        }
        """
        let running = try #require(session(source))
        let id = try #require(actionIDs(running.outcome).first)
        var outcome = running.outcome
        let gap = await longestMainThreadGap {
            outcome = await running.handle([.action(id)])
        }
        #expect(gap < longGapLimit)
        guard case .rendered(let view) = outcome else {
            Issue.record("expected a view, got \(outcome)")
            return
        }
        #expect(texts(in: view).first == "Total \(30 * 21_391)")
        #expect(running.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    private func gapOfSecondAction(_ actionBody: String) async throws -> (Duration, ViewOutcome) {
        let source = """
        import SwiftUI
        struct ContentView: View {
            @State private var text = ""
            @State private var size = 0
            var body: some View {
                VStack {
                    Button("Build") { text = String(repeating: "a/", count: 15_000_000) }
                    Button("Use \\(size)") { \(actionBody) }
                }
            }
        }
        """
        let running = try #require(session(source))
        let ids = actionIDs(running.outcome)
        let build = try #require(ids.first)
        let use = try #require(ids.dropFirst().first)
        _ = await running.handle([.action(build)])
        var outcome = running.outcome
        let gap = await longestMainThreadGap {
            outcome = await running.handle([.action(use)])
        }
        _ = running.close()
        return (gap, outcome)
    }

    @Test func prettyPrintingADeepValueLeavesTheMainThreadFree() async throws {
        let source = """
        import SwiftUI
        struct Node: Encodable {
            let children: [Node]
        }
        struct ContentView: View {
            @State private var size = 0
            var body: some View {
                Button("Size \\(size)") {
                    var leaves: [Node] = []
                    for _ in 0..<2_000 { leaves.append(Node(children: [])) }
                    var node = Node(children: leaves)
                    for _ in 0..<250 { node = Node(children: [node]) }
                    let encoder = JSONEncoder()
                    encoder.outputFormatting = .prettyPrinted
                    size = (try? encoder.encode(node))?.count ?? -1
                }
            }
        }
        """
        let running = try #require(session(source))
        let id = try #require(actionIDs(running.outcome).first)
        var outcome = running.outcome
        let gap = await longestMainThreadGap {
            outcome = await running.handle([.action(id)])
        }
        #expect(gap < longGapLimit)
        _ = outcome
        _ = running.close()
    }

    @Test func encodingAHugeStringLeavesTheMainThreadFree() async throws {
        let (gap, _) = try await gapOfSecondAction("size = (try? JSONEncoder().encode([text]))?.count ?? -1")
        #expect(gap < longGapLimit)
    }

    @Test func turningAHugeStringIntoDataLeavesTheMainThreadFree() async throws {
        let (gap, _) = try await gapOfSecondAction("size = Data(text.utf8).count")
        #expect(gap < longGapLimit)
    }

    @Test func turningHugeDataIntoAStringLeavesTheMainThreadFree() async throws {
        let (gap, _) = try await gapOfSecondAction("size = String(decoding: Data(text.utf8), as: UTF8.self).count")
        #expect(gap < longGapLimit)
    }

    @Test func appendingAHundredThousandElementsToStateInOneActionCompletes() async throws {
        let source = """
        import SwiftUI
        struct ContentView: View {
            @State private var items: [Int] = []
            var body: some View {
                Button("Count \\(items.count)") {
                    for index in 0..<100_000 { items.append(index) }
                }
            }
        }
        """
        let running = try #require(session(source))
        let id = try #require(actionIDs(running.outcome).first)
        let outcome = await running.handle([.action(id)])
        guard case .rendered(let view) = outcome else {
            Issue.record("expected a view, got \(outcome)")
            return
        }
        #expect(texts(in: view).first == "Count 100000")
        #expect(running.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func manyShortActionsShareTheSliceBudget() async throws {
        let running = try #require(session(spinningProgram))
        let id = try #require(actionIDs(running.outcome).dropFirst().first)
        var outcome = running.outcome
        let gap = await longestMainThreadGap {
            outcome = await running.handle(Array(repeating: .action(id), count: 200))
        }
        #expect(gap < longGapLimit)
        guard case .rendered(let view) = outcome else {
            Issue.record("expected a view")
            return
        }
        #expect(texts(in: view).dropFirst().first == "Short 200")
        #expect(running.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func aSlowRebuildLeavesTheMainThreadFree() async throws {
        let running = try #require(session(spinningProgram))
        let id = try #require(actionIDs(running.outcome).last)
        var outcome = running.outcome
        let gap = await longestMainThreadGap {
            outcome = await running.handle([.action(id)])
        }
        #expect(gap < longGapLimit)
        guard case .rendered(let view) = outcome else {
            Issue.record("expected a view")
            return
        }
        #expect(texts(in: view).last == "3000000")
        #expect(running.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func manyTasksSleepingAndWakingLeaveTheMainThreadFree() async throws {
        let running = try #require(session("""
        import SwiftUI

        struct ContentView: View {
            @State private var wakes = 0

            var body: some View {
                VStack {
                    Text("Wakes \\(wakes)")
                    Button("Start") {
                        for _ in 0..<200 {
                            Task {
                                for _ in 0..<20 {
                                    try? await Task.sleep(for: .milliseconds(1))
                                    wakes += 1
                                }
                            }
                        }
                    }
                }
            }
        }
        """))
        let id = try #require(actionIDs(running.outcome).first)
        let gap = await longestMainThreadGap {
            _ = await running.handle([.action(id)])
            let deadline = ContinuousClock.now + .seconds(20)
            while running.liveTaskCount > 0, ContinuousClock.now < deadline {
                try? await Task.sleep(for: .milliseconds(5))
            }
        }
        #expect(running.liveTaskCount == 0)
        #expect(gap < longGapLimit)
        try? await Task.sleep(for: .milliseconds(50))
        guard case .rendered(let view) = running.outcome else {
            Issue.record("expected a view, got \(running.outcome)")
            return
        }
        #expect(texts(in: view).first == "Wakes 4000")
        #expect(running.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func aTaskInATightLoopLeavesTheMainThreadFree() async throws {
        let running = try #require(session("""
        import SwiftUI

        struct ContentView: View {
            @State private var count = 0

            var body: some View {
                Button("Spin") {
                    Task {
                        while !Task.isCancelled {
                            count += 1
                        }
                    }
                }
            }
        }
        """, eventSteps: 3_000_000))
        let id = try #require(actionIDs(running.outcome).first)
        let gap = await longestMainThreadGap {
            _ = await running.handle([.action(id)])
            let deadline = ContinuousClock.now + .seconds(20)
            while trapReason(running.outcome) == nil, ContinuousClock.now < deadline {
                try? await Task.sleep(for: .milliseconds(5))
            }
        }
        #expect(trapReason(running.outcome) == TrapReason.stepLimitExceeded.message)
        #expect(gap < longGapLimit)
        #expect(running.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func aTaskWhoseLoopIterationsAreLongStillRestsWithinItsSlice() async throws {
        let running = try #require(session("""
        import SwiftUI

        struct ContentView: View {
            @State private var count = 0

            var body: some View {
                Button("Spin") {
                    Task {
                        var x = 0
                        while !Task.isCancelled {
                            x = (x + count) % 1000 * 3
                            x = (x + count) % 1000 * 3
                            x = (x + count) % 1000 * 3
                            x = (x + count) % 1000 * 3
                            x = (x + count) % 1000 * 3
                            x = (x + count) % 1000 * 3
                            x = (x + count) % 1000 * 3
                            x = (x + count) % 1000 * 3
                            x = (x + count) % 1000 * 3
                            x = (x + count) % 1000 * 3
                            x = (x + count) % 1000 * 3
                            x = (x + count) % 1000 * 3
                            x = (x + count) % 1000 * 3
                            x = (x + count) % 1000 * 3
                            x = (x + count) % 1000 * 3
                            x = (x + count) % 1000 * 3
                            x = (x + count) % 1000 * 3
                            x = (x + count) % 1000 * 3
                            x = (x + count) % 1000 * 3
                            x = (x + count) % 1000 * 3
                            x = (x + count) % 1000 * 3
                            x = (x + count) % 1000 * 3
                            x = (x + count) % 1000 * 3
                            x = (x + count) % 1000 * 3
                            x = (x + count) % 1000 * 3
                            x = (x + count) % 1000 * 3
                            x = (x + count) % 1000 * 3
                            x = (x + count) % 1000 * 3
                            x = (x + count) % 1000 * 3
                            x = (x + count) % 1000 * 3
                            x = (x + count) % 1000 * 3
                            x = (x + count) % 1000 * 3
                            x = (x + count) % 1000 * 3
                            x = (x + count) % 1000 * 3
                            x = (x + count) % 1000 * 3
                            x = (x + count) % 1000 * 3
                            x = (x + count) % 1000 * 3
                            x = (x + count) % 1000 * 3
                            x = (x + count) % 1000 * 3
                            x = (x + count) % 1000 * 3
                            x = (x + count) % 1000 * 3
                            x = (x + count) % 1000 * 3
                            x = (x + count) % 1000 * 3
                            x = (x + count) % 1000 * 3
                            x = (x + count) % 1000 * 3
                            x = (x + count) % 1000 * 3
                            x = (x + count) % 1000 * 3
                            x = (x + count) % 1000 * 3
                            x = (x + count) % 1000 * 3
                            x = (x + count) % 1000 * 3
                            x = (x + count) % 1000 * 3
                            x = (x + count) % 1000 * 3
                            x = (x + count) % 1000 * 3
                            x = (x + count) % 1000 * 3
                            x = (x + count) % 1000 * 3
                            x = (x + count) % 1000 * 3
                            x = (x + count) % 1000 * 3
                            x = (x + count) % 1000 * 3
                            x = (x + count) % 1000 * 3
                            x = (x + count) % 1000 * 3
                            count += 1
                        }
                    }
                }
            }
        }
        """, eventSteps: 200_000))
        let id = try #require(actionIDs(running.outcome).first)
        let gap = await longestMainThreadGap {
            _ = await running.handle([.action(id)])
            let deadline = ContinuousClock.now + .seconds(20)
            while trapReason(running.outcome) == nil, ContinuousClock.now < deadline {
                try? await Task.sleep(for: .milliseconds(5))
            }
        }
        #expect(trapReason(running.outcome) == TrapReason.stepLimitExceeded.message)
        #expect(gap < longGapLimit, "the main thread stalled for \(gap)")
        #expect(running.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func aTaskFormattingAtTheLargestPrecisionStillRestsWithinItsSlice() async throws {
        let running = try #require(session("""
        import SwiftUI

        struct ContentView: View {
            @State private var count = 0

            var body: some View {
                Button("Format") {
                    Task {
                        while !Task.isCancelled {
                            count += 1.5.formatted(.number.precision(.fractionLength(10_000))).count
                        }
                    }
                }
            }
        }
        """, eventSteps: 2_000_000))
        let id = try #require(actionIDs(running.outcome).first)
        let gap = await longestMainThreadGap {
            _ = await running.handle([.action(id)])
            let deadline = ContinuousClock.now + .seconds(20)
            while trapReason(running.outcome) == nil, ContinuousClock.now < deadline {
                try? await Task.sleep(for: .milliseconds(5))
            }
        }
        #expect(trapReason(running.outcome) == TrapReason.stepLimitExceeded.message)
        #expect(gap < longGapLimit, "the main thread stalled for \(gap)")
        #expect(running.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func aBodyFormattingAtTheLargestPrecisionInALoopStopsAtTheStepLimit() throws {
        func outcome(precision: Int) throws -> (ViewOutcome, Duration) {
            let cpuTimeAtStart = cpuTimeOfTheCurrentThread()
            let running = try #require(session("""
            import SwiftUI

            struct ContentView: View {
                var body: some View {
                    var n = 0
                    for _ in 0..<50_000 {
                        n += 1.5.formatted(.number.precision(.fractionLength(\(precision)))).count
                    }
                    return Text("\\(n)")
                }
            }
            """, limits: ResourceLimits(maximumSteps: 100_000_000)))
            let result = (running.outcome, cpuTimeOfTheCurrentThread() - cpuTimeAtStart)
            _ = running.close()
            return result
        }
        let cheap = try outcome(precision: 2)
        guard case .rendered = cheap.0 else {
            Issue.record("precision 2 did not render: \(cheap.0)")
            return
        }
        let expensive = try outcome(precision: 10_000)
        #expect(trapReason(expensive.0) == TrapReason.stepLimitExceeded.message)
        #expect(expensive.1 < .seconds(3), "50,000 formats at precision 10,000 computed for \(expensive.1)")
    }

    @Test func aCancelledTaskLoopingOnSleepLeavesTheMainThreadFree() async throws {
        let running = try #require(session("""
        import SwiftUI

        struct ContentView: View {
            @State private var count = 0
            @State private var job: Task<Void, Never>?

            var body: some View {
                VStack {
                    Text("\\(count)")
                    Button("Start") {
                        job = Task {
                            while true {
                                count += 1
                                try? await Task.sleep(for: .seconds(1))
                            }
                        }
                    }
                    Button("Stop") { job?.cancel() }
                }
            }
        }
        """))
        let ids = actionIDs(running.outcome)
        try #require(ids.count == 2)
        _ = await running.handle([.action(ids[0])])
        let countBefore = texts(in: try #require(renderedView(running.outcome))).first.flatMap { Int($0) } ?? 0
        let gap = await longestMainThreadGap {
            _ = await running.handle([.action(ids[1])])
            try? await Task.sleep(for: .seconds(1))
        }
        let countAfter = texts(in: try #require(renderedView(running.outcome))).first.flatMap { Int($0) } ?? 0
        #expect(countAfter > countBefore + 100, "the cancelled task stopped looping: \(countBefore) to \(countAfter)")
        #expect(gap < longGapLimit, "the main thread stalled for \(gap)")
        _ = running.close()
        let deadline = ContinuousClock.now + .seconds(5)
        while running.liveObjects > 0, ContinuousClock.now < deadline {
            try? await Task.sleep(for: .milliseconds(5))
        }
        #expect(running.liveObjects == 0, "a close during the looping task's batch releases everything when that batch stops")
    }

    @Test func manySmallDecodesLeaveTheMainThreadFree() async throws {
        let running = try #require(session("""
        import SwiftUI

        func parse() -> Int {
            (try? JSONDecoder().decode(Int.self, from: Data("1".utf8))) ?? 0
        }

        struct ContentView: View {
            @State private var total = 0

            var body: some View {
                Button("Decode \\(total)") {
                    Task {
                        var sum = 0
                        for _ in 0..<3_000 {
                            sum += parse()
                        }
                        total = sum
                    }
                }
            }
        }
        """))
        let id = try #require(actionIDs(running.outcome).first)
        let gap = await longestMainThreadGap {
            _ = await running.handle([.action(id)])
            let deadline = ContinuousClock.now + .seconds(30)
            while running.liveTaskCount > 0, ContinuousClock.now < deadline {
                try? await Task.sleep(for: .milliseconds(5))
            }
        }
        #expect(texts(in: try #require(renderedView(running.outcome))).first == "Decode 3000")
        #expect(gap < longGapLimit, "the main thread stalled for \(gap)")
        #expect(running.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func aCancelledCallerStillYields() async throws {
        let running = try #require(session(spinningProgram))
        let id = try #require(actionIDs(running.outcome).first)
        let gap = await longestMainThreadGap {
            let task = Task { @MainActor in await running.handle([.action(id)]) }
            task.cancel()
            _ = await task.value
        }
        #expect(gap < longGapLimit)
        #expect(running.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func closingDuringAnActionStopsItSafely() async throws {
        let running = try #require(session(spinningProgram))
        let id = try #require(actionIDs(running.outcome).first)
        let task = Task { @MainActor in await running.handle([.action(id)], slice: .zero) }
        try #require(await batchIsResting(running))
        let early = running.close()
        let outcome = await task.value
        #expect(early.liveObjects > 0)
        #expect(trapReason(outcome)?.contains("closed") == true)
        #expect(running.liveObjects == 0)
        #expect(trapReason(await running.handle([.action(id)])) != nil)
        #expect(trapReason(running.perform(action: id)) != nil)
    }

    @Test func callsDuringABatchDoNotTouchTheMachine() async throws {
        let running = try #require(session(shortSpinningProgram))
        let ids = actionIDs(running.outcome)
        let long = try #require(ids.first)
        let short = try #require(ids.dropFirst().first)
        let before = running.outcome
        let task = Task { @MainActor in await running.handle([.action(long)], slice: .zero) }
        try #require(await batchIsResting(running))
        #expect(renderedView(running.perform(action: short)) == renderedView(before))
        #expect(renderedView(running.write(binding: 0, .bool(true))) == renderedView(before))
        #expect(renderedView(await running.handle([.action(short)])) == renderedView(before))
        #expect(renderedView(before) != nil)
        guard case .rendered(let view) = await task.value else {
            Issue.record("expected a view")
            return
        }
        #expect(texts(in: view).prefix(2) == ["Long 1", "Short 1"])
        #expect(running.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func aRealWriteDuringABatchIsRefused() async throws {
        let program = """
        import SwiftUI

        struct ContentView: View {
            @State private var isOn = false
            @State private var count = 0

            var body: some View {
                VStack {
                    Toggle("On", isOn: $isOn)
                    Button("Spin \\(count)") {
                        var i = 0
                        while i < 30000 { i += 1 }
                        count += 1
                    }
                }
            }
        }
        """
        let running = try #require(session(program))
        let toggle = try #require(bindingIDs(running.outcome).first)
        let spin = try #require(actionIDs(running.outcome).first)
        let task = Task { @MainActor in await running.handle([.action(spin)], slice: .zero) }
        try #require(await batchIsResting(running))
        running.write(binding: toggle, .bool(true))
        _ = await task.value
        #expect(bindingValues(running.outcome) == [.bool(false)])
        #expect(running.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func busyWorkBetweenBatchesDoesNotResetTheBudget() async throws {
        let running = try #require(session(spinningProgram))
        let short = try #require(actionIDs(running.outcome).dropFirst().first)
        let gap = await longestMainThreadGap {
            for _ in 0..<10 {
                _ = await running.handle(Array(repeating: .action(short), count: 6))
                let busyUntil = ContinuousClock.now + .milliseconds(5)
                while ContinuousClock.now < busyUntil {}
            }
        }
        #expect(gap < longGapLimit)
        #expect(running.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func aQuickBatchAfterAnIdleWaitRunsWithoutResting() async throws {
        let running = try #require(session(spinningProgram))
        let short = try #require(actionIDs(running.outcome).dropFirst().first)
        let slice = defaultSlice * 16
        for _ in 0..<3 {
            try await Task.sleep(for: slice + defaultSlice * 3)
            let rested = MainActorFlag()
            Task { @MainActor in rested.isFinished = true }
            _ = await running.handle([.action(short)], slice: slice)
            #expect(!rested.isFinished, "the batch handed the main thread back before it finished")
        }
        #expect(running.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func aBatchQueuedInTheSameTurnSharesTheSlice() async throws {
        let running = try #require(session(spinningProgram))
        let short = try #require(actionIDs(running.outcome).dropFirst().first)
        let batch = Array(repeating: ProgramEvent.action(short), count: 20)
        _ = await running.handle(batch, slice: .seconds(10))
        var fastest = Duration.seconds(10)
        for _ in 0..<3 {
            try await Task.sleep(for: .milliseconds(20))
            let start = ContinuousClock.now
            _ = await running.handle(batch, slice: .seconds(10))
            fastest = min(fastest, ContinuousClock.now - start)
        }
        let slice = fastest * 8
        let batchesQueued = 64
        try await Task.sleep(for: .milliseconds(50))
        let marker = MainActorFlag()
        let queued = Task { @MainActor in
            var handled = 0
            while handled < batchesQueued, !marker.isFinished {
                _ = await running.handle(batch, slice: slice)
                handled += 1
            }
            return handled
        }
        Task { @MainActor in marker.isFinished = true }
        let handledBeforeResting = await queued.value
        #expect(
            handledBeforeResting < batchesQueued,
            "\(batchesQueued) batches queued in one turn, each about an eighth of the slice, never rested, so each took a slice of its own"
        )
        #expect(running.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test func eventsAreHandledInOrderWithOneRebuild() async throws {
        let program = """
        import SwiftUI

        func rendered(_ log: String) -> String {
            print("render")
            return log
        }

        struct ContentView: View {
            @State private var log = ""
            @State private var name = ""

            var body: some View {
                VStack {
                    Button("A") { log += "a" }
                    Button("B") { log += "b" + name }
                    TextField("Name", text: $name)
                    Text(rendered(log))
                }
            }
        }
        """
        let running = try #require(session(program))
        let ids = actionIDs(running.outcome)
        let field = try #require(bindingIDs(running.outcome).first)
        _ = running.takeOutput()
        let outcome = await running.handle([.action(ids[0]), .write(field, .string("x")), .action(ids[1]), .action(ids[0])])
        guard case .rendered(let view) = outcome else {
            Issue.record("expected a view")
            return
        }
        #expect(texts(in: view).last == "abxa")
        #expect(running.takeOutput() == "render\n")
        #expect(running.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }
}
}

@MainActor
@Test func eachActionInABatchGetsItsOwnStepBudget() async throws {
    let running = try #require(session(spinningProgram, eventSteps: 100_000))
    let short = try #require(actionIDs(running.outcome).dropFirst().first)
    let outcome = await running.handle(Array(repeating: .action(short), count: 20))
    guard case .rendered(let view) = outcome else {
        Issue.record("expected a view, got \(trapReason(outcome) ?? "nothing")")
        return
    }
    #expect(texts(in: view).dropFirst().first == "Short 20")
    #expect(running.close() == LeakReport(liveObjects: 0, liveBytes: 0))
}

@MainActor
@Test func aTrapStopsTheRestOfTheBatch() async throws {
    let program = """
    import SwiftUI

    struct ContentView: View {
        @State private var items: [Int] = []

        var body: some View {
            VStack {
                Button("Trap") { items[3] = 1 }
                Button("After") { print("after") }
            }
        }
    }
    """
    let running = try #require(session(program))
    let ids = actionIDs(running.outcome)
    let outcome = await running.handle([.action(ids[0]), .action(ids[1])])
    #expect(trapReason(outcome) != nil)
    #expect(!running.takeOutput().contains("after"))
    #expect(running.close() == LeakReport(liveObjects: 0, liveBytes: 0))
}

@MainActor
@Test(arguments: [1, 3])
func handledEventsMatchUnslicedOnes(stepQuantum: Int) async throws {
    guard case .compiled(let compiled) = compileProgram(source: spinningProgram) else {
        Issue.record("program was rejected")
        return
    }
    let whole = ProgramSession(compiled)
    let sliced = ProgramSession(compiled, stepQuantum: stepQuantum)
    let short = try #require(actionIDs(whole.outcome).dropFirst().first)
    whole.perform(action: short)
    whole.perform(action: short)
    _ = await sliced.handle([.action(short), .action(short)])
    guard case .rendered(let expected) = whole.outcome, case .rendered(let view) = sliced.outcome else {
        Issue.record("expected views")
        return
    }
    #expect(view == expected)
    #expect(sliced.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    _ = whole.close()
}

private let forEachProgram = """
import SwiftUI

struct Row: View {
    let name: String
    @State private var taps = 0

    var body: some View {
        Button("\\(name) \\(taps)") {
            taps += 1
            print("tapped", name)
        }
    }
}

struct ContentView: View {
    @State private var names = ["A", "B", "C"]

    var body: some View {
        VStack {
            Button("Remove first") {
                var rest: [String] = []
                for index in 1..<names.count {
                    rest.append(names[index])
                }
                names = rest
            }
            ForEach(names, id: \\.self) { name in
                Row(name: name)
            }
        }
    }
}
"""

@Test func forEachRowsKeepTheirIdentityWhenAnEarlierRowGoes() throws {
    let running = try #require(session(forEachProgram))
    let ids = actionIDs(running.outcome)
    #expect(ids.count == 4)
    running.perform(action: ids[2])
    running.perform(action: ids[2])
    #expect(running.takeOutput() == "tapped B\ntapped B\n")
    running.perform(action: ids[0])
    let after = actionIDs(running.outcome)
    #expect(after == [ids[0], ids[2], ids[3]])
    guard case .rendered(let view) = running.outcome else {
        Issue.record("expected a view")
        return
    }
    #expect(texts(in: view) == ["Remove first", "B", " 2", "C", " 0"])
    running.perform(action: ids[1])
    #expect(running.takeOutput() == "")
    #expect(running.close() == LeakReport(liveObjects: 0, liveBytes: 0))
}

@Test(arguments: [1, 3])
func forEachBuildsTheSameTreeWhenPaused(stepQuantum: Int) throws {
    guard case .compiled(let compiled) = compileProgram(source: forEachProgram) else {
        Issue.record("program was rejected")
        return
    }
    let whole = evaluateRootView(compiled)
    let sliced = evaluateRootView(compiled, stepQuantum: stepQuantum)
    guard case .rendered(let expected) = whole.outcome, case .rendered(let view) = sliced.outcome else {
        Issue.record("expected views")
        return
    }
    #expect(view == expected)
    #expect(sliced.leftover == LeakReport(liveObjects: 0, liveBytes: 0))
}

@Test func forEachRowsKeyedByNumbersKeepTheirState() throws {
    let program = forEachProgram
        .replacingOccurrences(of: "@State private var names = [\"A\", \"B\", \"C\"]", with: "@State private var names = [10, 20, 30]")
        .replacingOccurrences(of: "let name: String", with: "let name: Int")
        .replacingOccurrences(of: "var rest: [String] = []", with: "var rest: [Int] = []")
    let running = try #require(session(program))
    let ids = actionIDs(running.outcome)
    #expect(ids.count == 4)
    running.perform(action: ids[2])
    running.perform(action: ids[0])
    #expect(actionIDs(running.outcome) == [ids[0], ids[2], ids[3]])
    guard case .rendered(let view) = running.outcome else {
        Issue.record("expected a view, got \(trapReason(running.outcome) ?? "nothing")")
        return
    }
    #expect(texts(in: view) == ["Remove first", "20 1", "30 0"])
    #expect(running.close() == LeakReport(liveObjects: 0, liveBytes: 0))
}

@Test func forEachWithDuplicateOrNoElementsBuilds() throws {
    let program = """
    import SwiftUI

    let empty: [Int] = []
    let repeated = [1, 1, 2]

    struct ContentView: View {
        var body: some View {
            VStack {
                ForEach(empty, id: \\.self) { value in
                    Text("\\(value)")
                }
                ForEach(repeated, id: \\.self) { value in
                    Text("v\\(value)")
                }
            }
        }
    }
    """
    guard case .compiled(let compiled) = compileProgram(source: program) else {
        Issue.record("program was rejected")
        return
    }
    let result = evaluateRootView(compiled)
    guard case .rendered(let view) = result.outcome else {
        Issue.record("expected a view")
        return
    }
    #expect(texts(in: view) == ["v1", "v1", "v2"])
    #expect(result.leftover == LeakReport(liveObjects: 0, liveBytes: 0))
}

@Test(arguments: [40, 65, 70])
func deeplyNestedForEachIsRejectedOrBuilt(depth: Int) throws {
    let nested = String(repeating: "ForEach(0..<1) { _ in ", count: depth) + "Text(\"x\")" + String(repeating: " }", count: depth)
    let program = """
    import SwiftUI

    struct ContentView: View {
        var body: some View {
            VStack {
                \(nested)
            }
        }
    }
    """
    switch compileProgram(source: program) {
    case .rejected(let diagnostics):
        #expect(depth > 40)
        #expect(diagnostics.contains { $0.item.contains("nested too deeply") })
    case .compiled(let compiled):
        let result = evaluateRootView(compiled)
        guard case .rendered = result.outcome else {
            Issue.record("depth \(depth) was accepted but did not render: \(trapReason(result.outcome) ?? "no view")")
            return
        }
    }
}

@Test func aHugeForEachTrapsWhileBuilding() throws {
    let program = """
    import SwiftUI

    struct ContentView: View {
        let count = 5000000

        var body: some View {
            VStack {
                ForEach(0..<count, id: \\.self) { value in
                    Text("x")
                }
            }
        }
    }
    """
    guard case .compiled(let compiled) = compileProgram(source: program) else {
        Issue.record("program was rejected")
        return
    }
    let start = ContinuousClock.now
    let result = evaluateRootView(compiled)
    guard case .trapped(let trap) = result.outcome else {
        Issue.record("expected a trap")
        return
    }
    #expect(trap.reason.contains("too large"))
    #expect(trap.line == 8)
    #expect(ContinuousClock.now - start < .seconds(5))
    #expect(result.leftover == LeakReport(liveObjects: 0, liveBytes: 0))
}

@Test func forEachOverAnInvalidRangeTraps() throws {
    let program = """
    import SwiftUI

    struct ContentView: View {
        let low = 3

        var body: some View {
            VStack {
                ForEach(low..<1, id: \\.self) { value in
                    Text("\\(value)")
                }
            }
        }
    }
    """
    guard case .compiled(let compiled) = compileProgram(source: program) else {
        Issue.record("program was rejected")
        return
    }
    let result = evaluateRootView(compiled)
    guard case .trapped(let trap) = result.outcome else {
        Issue.record("expected a trap")
        return
    }
    #expect(trap.reason.contains("lowerBound"))
    #expect(result.leftover == LeakReport(liveObjects: 0, liveBytes: 0))
}

@Test func anUnknownActionIsIgnored() throws {
    let program = """
    import SwiftUI

    struct ContentView: View {
        var body: some View {
            Button("Tap") {}
        }
    }
    """
    let running = try #require(session(program))
    running.perform(action: 99)
    running.perform(action: -1)
    #expect(trapReason(running.outcome) == nil)
    #expect(running.close() == LeakReport(liveObjects: 0, liveBytes: 0))
}

@Test(arguments: [1, 3])
func anActionAndItsRebuildSurvivePausing(stepQuantum: Int) throws {
    let program = """
    import SwiftUI

    func label(_ value: Int) -> String {
        var total = 0
        var i = 0
        while i < value {
            total += i
            i += 1
        }
        return String(total)
    }

    struct ContentView: View {
        @State private var count = 10

        var body: some View {
            VStack {
                Text(label(count))
                Button("Add") {
                    var i = 0
                    while i < 5 { i += 1 }
                    count += i
                }
            }
        }
    }
    """
    guard case .compiled(let compiled) = compileProgram(source: program) else {
        Issue.record("program was rejected")
        return
    }
    let whole = ProgramSession(compiled)
    let sliced = ProgramSession(compiled, stepQuantum: stepQuantum)
    whole.perform(action: firstAction(whole))
    sliced.perform(action: firstAction(sliced))
    guard case .rendered(let expected) = whole.outcome, case .rendered(let view) = sliced.outcome else {
        Issue.record("expected views")
        return
    }
    #expect(view == expected)
    #expect(sliced.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    _ = whole.close()
}

@Test func repeatedActionsDoNotLeakPreviousClosures() throws {
    let program = """
    import SwiftUI

    struct ContentView: View {
        @State private var count = 0

        var body: some View {
            Button("Tap \\(count)") { count += 1 }
        }
    }
    """
    let running = try #require(session(program))
    for _ in 0..<1000 {
        running.perform(action: firstAction(running))
    }
    #expect(running.close() == LeakReport(liveObjects: 0, liveBytes: 0))
}

@Test(arguments: [
    """
    struct Box { var name: String; var note: String? }
    func read() -> String { box.name }
    print(read())
    let box = Box(name: "a", note: nil)
    """,
    """
    enum Tag { case named(String); case empty }
    func read() -> String {
        switch tag {
        case .named(let text): return text
        case .empty: return "empty"
        }
    }
    print(read())
    let tag = Tag.named("a")
    """,
])
func aGlobalReadBeforeItsInitializationTraps(source: String) {
    let result = runProgram(source: source)
    #expect(describe(result.outcome).contains("before its initialization"), "\(describe(result.outcome))")
}

@Test func deeplyNestedStructsCompileQuickly() {
    var source = "struct A0 {}\n"
    for level in 1...40 {
        source += "struct A\(level) { var a: A\(level - 1); var b: A\(level - 1) }\n"
    }
    source += "func m1() -> A1 { A1(a: A0(), b: A0()) }\n"
    for level in 2...40 {
        source += "func m\(level)() -> A\(level) { A\(level)(a: m\(level - 1)(), b: m\(level - 1)()) }\n"
    }
    source += "let g = m40()\nfunc r() -> A40 { g }\n"
    #expect(compileCPUTime(source).cpuTime < .seconds(3))
}

@Test(arguments: ["values?[0] = f40()", "var x = 1; x = 1 + f40(); values = [x]"])
func walksSkipSharedDefaultArguments(statement: String) {
    var source = "func f0() -> Int { 0 }\n"
    for level in 1...40 {
        source += "func f\(level)(_ a: Int = f\(level - 1)(), _ b: Int = f\(level - 1)()) -> Int { a + b }\n"
    }
    source += "func run() {\n    var values: [Int]? = [0]\n    \(statement)\n    print(values ?? [])\n}\nrun()\n"
    let (outcome, cpuTime) = compileCPUTime(source)
    #expect(cpuTime < .seconds(15))
    guard case .rejected(let diagnostics) = outcome else {
        Issue.record("expected the expansion limit")
        return
    }
    #expect(diagnostics.contains { $0.item == "this program expands to too much code" })
}

private func rootOutcome(_ body: String) -> ViewOutcome? {
    let source = """
    import SwiftUI

    \(body)
    """
    guard case .compiled(let compiled) = compileProgram(source: source) else { return nil }
    return evaluateRootView(compiled).outcome
}

@Test func aVeryDeepViewTreeTraps() {
    let outcome = rootOutcome("""
    struct Nest: View {
        let depth: Int

        var body: some View {
            if depth > 0 {
                Nest(depth: depth - 1)
            } else {
                Text("end")
            }
        }
    }

    struct ContentView: View {
        var body: some View { Nest(depth: 90000) }
    }
    """)
    #expect(outcome.flatMap(trapReason)?.contains("view tree") == true)
}

@Test func aTreeTrapLeaksNothing() throws {
    let source = """
    import SwiftUI

    struct Nest: View {
        let depth: Int

        var body: some View {
            if depth > 0 {
                VStack {
                    Button("Tap") { }
                    Nest(depth: depth - 1)
                }
            } else {
                Text("end")
            }
        }
    }

    struct ContentView: View {
        var body: some View { Nest(depth: 500) }
    }
    """
    guard case .compiled(let compiled) = compileProgram(source: source) else {
        Issue.record("program was rejected")
        return
    }
    let result = evaluateRootView(compiled)
    #expect(trapReason(result.outcome)?.contains("view tree") == true)
    #expect(result.leftover == LeakReport(liveObjects: 0, liveBytes: 0))
}

@Test func tooManyConditionsAreRejected() {
    let conditions = Array(repeating: "a", count: 65).joined(separator: ", ")
    let source = """
    import SwiftUI

    struct ContentView: View {
        let a = true
        var body: some View {
            if \(conditions) { Text("x") }
        }
    }
    """
    guard case .rejected = compileProgram(source: source) else {
        Issue.record("expected a rejection")
        return
    }
}

@Test func aVeryWideViewTreeTraps() {
    let outcome = rootOutcome("""
    struct Wide: View {
        let n: Int

        var body: some View {
            if n > 0 {
                VStack {
                    Wide(n: n - 1)
                    Wide(n: n - 1)
                }
            } else {
                Text("x")
            }
        }
    }

    struct ContentView: View {
        var body: some View { Wide(n: 20) }
    }
    """)
    #expect(outcome.flatMap(trapReason)?.contains("view tree") == true)
}

@Test func aButtonInsideAChildOfAButtonTraps() {
    let outcome = rootOutcome("""
    struct Inner: View {
        var body: some View { Button("Inner") { } }
    }

    struct ContentView: View {
        var body: some View {
            Button(action: { }) { Inner() }
        }
    }
    """)
    #expect(outcome.flatMap(trapReason)?.contains("Button") == true)
}

@Test func aLongElseIfChainIsRejectedOrBuilt() {
    var chain = "if value == 0 { Text(\"0\") }"
    for index in 1...200 {
        chain += " else if value == \(index) { Text(\"\(index)\") }"
    }
    let outcome = rootOutcome("""
    struct ContentView: View {
        let value = 3
        var body: some View { \(chain) }
    }
    """)
    #expect(outcome == nil)
}

@Test func aViewContainingItselfTraps() throws {
    let source = """
    import SwiftUI

    struct Loop: View {
        var body: some View {
            VStack {
                Text("a")
                Loop()
            }
        }
    }

    struct ContentView: View {
        var body: some View {
            Loop()
        }
    }
    """
    guard case .compiled(let compiled) = compileProgram(source: source) else {
        Issue.record("program was rejected")
        return
    }
    let limits = ResourceLimits(maximumSteps: 100_000, maximumCallDepth: 1000)
    let result = evaluateRootView(compiled, limits: limits)
    #expect(trapReason(result.outcome) != nil)
    #expect(result.leftover == LeakReport(liveObjects: 0, liveBytes: 0))
}

@Test(arguments: [1, 3])
func conditionalsBuildTheSameViewWhenPaused(stepQuantum: Int) throws {
    let source = """
    import SwiftUI

    func isLarge(_ value: Int) -> Bool {
        var i = 0
        while i < 10 { i += 1 }
        return value > i
    }

    struct Row: View {
        let value: Int

        var body: some View {
            if isLarge(value) {
                Text("large")
            } else {
                Text("small")
            }
        }
    }

    struct ContentView: View {
        var body: some View {
            VStack {
                Row(value: 3)
                Row(value: 30)
            }
        }
    }
    """
    guard case .compiled(let compiled) = compileProgram(source: source) else {
        Issue.record("program was rejected")
        return
    }
    let whole = evaluateRootView(compiled)
    let sliced = evaluateRootView(compiled, stepQuantum: stepQuantum)
    guard case .rendered(let expected) = whole.outcome, case .rendered(let view) = sliced.outcome else {
        Issue.record("expected views")
        return
    }
    #expect(view == expected)
    #expect(sliced.leftover == LeakReport(liveObjects: 0, liveBytes: 0))
}

@Test func stateOfRemovedViewsIsReleased() throws {
    let program = """
    import SwiftUI

    struct Counter: View {
        @State private var names: [String] = ["a"]

        var body: some View {
            Text("\\(names.count)")
        }
    }

    struct ContentView: View {
        @State private var show = true

        var body: some View {
            VStack {
                Button("Flip") { show = !show }
                if show {
                    Counter()
                }
            }
        }
    }
    """
    let running = try #require(session(program))
    running.perform(action: firstAction(running))
    running.perform(action: firstAction(running))
    let settled = running.liveObjects
    for _ in 0..<500 {
        running.perform(action: firstAction(running))
    }
    #expect(running.liveObjects <= settled + 8)
    #expect(running.close() == LeakReport(liveObjects: 0, liveBytes: 0))
}

@Test(arguments: [1, 3])
func childStateSurvivesPausing(stepQuantum: Int) throws {
    let program = """
    import SwiftUI

    func spin() {
        var i = 0
        while i < 8 { i += 1 }
    }

    struct Counter: View {
        @State private var count = 0

        var body: some View {
            Button("\\(count)") {
                spin()
                count += 1
            }
        }
    }

    struct ContentView: View {
        var body: some View {
            HStack {
                Counter()
                Counter()
            }
        }
    }
    """
    guard case .compiled(let compiled) = compileProgram(source: program) else {
        Issue.record("program was rejected")
        return
    }
    let whole = ProgramSession(compiled)
    let sliced = ProgramSession(compiled, stepQuantum: stepQuantum)
    for position in [0, 1, 1] {
        whole.perform(action: try #require(actionIDs(whole.outcome).dropFirst(position).first))
        sliced.perform(action: try #require(actionIDs(sliced.outcome).dropFirst(position).first))
    }
    guard case .rendered(let expected) = whole.outcome, case .rendered(let view) = sliced.outcome else {
        Issue.record("expected views")
        return
    }
    #expect(view == expected)
    #expect(texts(in: view) == ["1", "2"])
    #expect(sliced.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    _ = whole.close()
}

@Test func aVeryLongModifierChainIsRejected() {
    let chain = String(repeating: ".bold()", count: 129)
    let source = """
    import SwiftUI

    struct ContentView: View {
        var body: some View {
            Text("a")\(chain)
        }
    }
    """
    guard case .rejected(let diagnostics) = compileProgram(source: source) else {
        Issue.record("expected a rejection")
        return
    }
    #expect(diagnostics.contains { $0.item == "view expression is nested too deeply" })
}

private func nestedErasedViews(_ depth: Int, placedTwice: Bool) -> String {
    let opening = String(repeating: "Card { ", count: depth)
    let closing = String(repeating: " }", count: depth)
    return """
    import SwiftUI

    struct Card<Content: View>: View {
        @ViewBuilder let content: () -> Content

        var body: some View {
            VStack {
                content()
                \(placedTwice ? "content()" : "")
            }
        }
    }

    struct ContentView: View {
        var body: some View {
            \(opening)Text("leaf")\(closing)
        }
    }
    """
}

@Test func erasedContentPlacedTwiceAtEveryLevelStopsQuickly() throws {
    let started = ContinuousClock.now
    let program = try #require(session(nestedErasedViews(40, placedTwice: true)))
    guard case .trapped(let trap) = program.outcome else {
        Issue.record("expected a trap, got \(program.outcome)")
        return
    }
    #expect(trap.cause == .viewTreeTooLarge || trap.cause == .stepLimitExceeded, "\(trap.cause)")
    #expect(ContinuousClock.now - started < .seconds(10))
    #expect(program.close() == LeakReport(liveObjects: 0, liveBytes: 0))
}

@Test func erasedViewsNestedToTheViewDepthLimitCompileOnTheCompilerThread() {
    var deepestCompiled = 0
    for depth in [60, 70, 80, 90, 100, 110, 120, 127, 128, 200] {
        switch compileProgram(source: nestedErasedViews(depth, placedTwice: false)) {
        case .rejected(let diagnostics):
            let isDepthLimit = diagnostics.contains { $0.item.contains("nested too deeply") || $0.item.contains("maximum nesting level") }
            #expect(isDepthLimit, "depth \(depth): \(diagnostics.map(\.item))")
        case .compiled:
            deepestCompiled = depth
        }
    }
    #expect(deepestCompiled >= 60 && deepestCompiled <= 128, "deepest compiled \(deepestCompiled)")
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

@Test func aCallPastTheDepthLimitIsReportedAtTheCallersLine() {
    let source = """
    func down(_ n: Int) -> Int {
        let next = n + 1
        return across(next) + 1
    }

    func across(_ n: Int) -> Int {
        let next = n + 1
        let deeper = down(next)
        return deeper + 1
    }
    print(down(0))
    """
    let result = runProgram(source: source, limits: ResourceLimits(maximumCallDepth: 500))
    guard case .trapped(let trap) = result.outcome else {
        Issue.record("expected a trap, got \(result.outcome)")
        return
    }
    #expect(trap.reason == "call depth limit exceeded")
    #expect(trap.line == 3)
}

@Test func errorsThrownThroughDeepRecursionStopAtTheCallDepthLimitOrUnwindEveryFrame() {
    let source = """
    struct Bottom: Error {
        let depth: Int
    }
    func down(_ n: Int) throws -> Int {
        if n == 0 { throw Bottom(depth: n) }
        return try down(n - 1) + 1
    }
    do {
        print(try down(DEPTH))
    } catch {
        print("caught", error)
    }
    """
    let unwound = runProgram(source: source.replacingOccurrences(of: "DEPTH", with: "400"), limits: ResourceLimits(maximumCallDepth: 500))
    guard case .completed = unwound.outcome else {
        Issue.record("expected the error to unwind every frame, got \(unwound.outcome)")
        return
    }
    #expect(unwound.output == "caught Bottom(depth: 0)\n")
    let tooDeep = runProgram(source: source.replacingOccurrences(of: "DEPTH", with: "600"), limits: ResourceLimits(maximumCallDepth: 500))
    guard case .trapped(let trap) = tooDeep.outcome else {
        Issue.record("expected a trap, got \(tooDeep.outcome)")
        return
    }
    #expect(trap.reason == "call depth limit exceeded")
    #expect(measureLeaks(source: source.replacingOccurrences(of: "DEPTH", with: "400")) == LeakReport(liveObjects: 0, liveBytes: 0))
}

@Test func aLoopOfThrowsAndCatchesStopsAtTheStepLimit() {
    let source = """
    enum Again: Error {
        case again(String)
    }
    func fail(_ label: String) throws {
        throw Again.again(label)
    }
    var caught = 0
    while true {
        do {
            try fail("round")
        } catch {
            caught += 1
        }
    }
    """
    let result = runProgram(source: source, limits: ResourceLimits(maximumSteps: 100_000), stepQuantum: 7)
    guard case .trapped(let trap) = result.outcome else {
        Issue.record("expected a trap, got \(result.outcome)")
        return
    }
    #expect(trap.reason == "step limit exceeded")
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

@Test(arguments: ["split(separator: \",\")", "components(separatedBy: \",\")"])
func splittingIntoMorePiecesThanFitStopsAtTheMemoryLimit(call: String) {
    let source = "import SwiftUI\nlet text = String(repeating: \"a,\", count: 2_000_000)\nprint(text.\(call).count)"
    let result = runProgram(source: source, limits: ResourceLimits(maximumHeapBytes: 1 << 24))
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

@Test func longClosureChainReleasesWithoutOverflowingTheStack() {
    let source = """
    func run() {
        var action: () -> Int = { 0 }
        for _ in 0..<200000 {
            let previous = action
            action = { previous() }
        }
        action = { 1 }
        print(action())
    }
    run()
    """
    #expect(runProgram(source: source).output == "1\n")
}

@Test func deeplyNestedArrayTypeIsRejectedQuickly() {
    let depth = 300
    let source = "let x: " + String(repeating: "[", count: depth) + "Int" + String(repeating: "]", count: depth) + " = []"
    guard case .rejected = runProgram(source: source).outcome else {
        Issue.record("expected a diagnostic")
        return
    }
}

@Test func deeplyNestedFunctionTypeIsRejected() {
    let source = "let x: " + String(repeating: "() -> ", count: 3000) + "Int"
    guard case .rejected = runProgram(source: source).outcome else {
        Issue.record("expected a diagnostic")
        return
    }
}

@Test func longElseIfChainIsRejectedInsteadOfOverflowingTheStack() {
    let branches = (0..<10000).map { " else if x == \($0) { print(1) }" }.joined()
    let source = "let x = 1\nif x == 0 { print(0) }" + branches
    guard case .rejected = runProgram(source: source).outcome else {
        Issue.record("expected a diagnostic")
        return
    }
}

@Test func manySiblingBracketNestsAreRejectedQuickly() {
    let nest = String(repeating: "[", count: 12) + "1" + String(repeating: "]", count: 12)
    let source = Array(repeating: "let _ = \(nest)", count: 5000).joined(separator: "\n")
    guard case .rejected = runProgram(source: source).outcome else {
        Issue.record("expected a diagnostic")
        return
    }
}

@Test func enormousValueTypesAreRejectedInsteadOfHanging() {
    var declarations = ["struct S0 { var a = 0; var b = 0 }"]
    for level in 1...70 {
        declarations.append("struct S\(level) { var a = S\(level - 1)(); var b = S\(level - 1)() }")
    }
    declarations.append("let value = S70()")
    guard case .rejected = runProgram(source: declarations.joined(separator: "\n")).outcome else {
        Issue.record("expected a diagnostic")
        return
    }
}

@Test func exponentialDefaultExpansionIsRejectedInsteadOfHanging() {
    var declarations = ["struct S0 {}"]
    for level in 1...70 {
        declarations.append("struct S\(level) { var a = S\(level - 1)(); var b = S\(level - 1)() }")
    }
    declarations.append("let value = S70()")
    guard case .rejected = runProgram(source: declarations.joined(separator: "\n")).outcome else {
        Issue.record("expected a diagnostic")
        return
    }
}

@Test func deepRecursionIsChargedAgainstTheMemoryLimit() {
    let source = "func down(_ n: Int) -> Int { n == 0 ? 0 : down(n - 1) + 1 }\nprint(down(100000))"
    let result = runProgram(source: source, limits: ResourceLimits(maximumHeapBytes: 1 << 18))
    guard case .trapped(let trap) = result.outcome else {
        Issue.record("expected a trap, got \(result.outcome)")
        return
    }
    #expect(trap.reason == "memory limit exceeded")
}

@Test func printedOutputIsChargedAgainstTheMemoryLimit() {
    let source = "var i = 0\nwhile i < 1000000 { print(\"xxxxxxxxxxxxxxxx\"); i += 1 }"
    let result = runProgram(source: source, limits: ResourceLimits(maximumHeapBytes: 1 << 20))
    guard case .trapped(let trap) = result.outcome else {
        Issue.record("expected a trap, got \(result.outcome)")
        return
    }
    #expect(trap.reason == "memory limit exceeded")
}

@Test func compilingDeepSourceIsSafeFromATinyCallerStack() async {
    let opening = String(repeating: "(", count: 80)
    let closing = String(repeating: ")", count: 80)
    let source = "print(\(opening)1\(closing))"
    let didCompile = await withCheckedContinuation { continuation in
        let thread = Thread {
            if case .compiled = compileProgram(source: source) {
                continuation.resume(returning: true)
            } else {
                continuation.resume(returning: false)
            }
        }
        thread.stackSize = 1 << 16
        thread.start()
    }
    #expect(didCompile)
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

private func visibleTexts(_ outcome: ViewOutcome) -> [String] {
    renderedView(outcome).map { texts(in: $0) } ?? []
}

@Test(arguments: ["switch", "if let"])
func eachConditionalBranchKeepsItsOwnState(form: String) throws {
    let choice = form == "switch" ? """
            switch mode {
            case 0: Counter(name: "First")
            case 1: Counter(name: "Second")
            default: Counter(name: "Third")
            }
    """ : """
            if let named = name(mode, 0, "First") {
                Counter(name: named)
            } else if let named = name(mode, 1, "Second") {
                Counter(name: named)
            } else {
                Counter(name: "Third")
            }
    """
    let program = """
    import SwiftUI

    func name(_ mode: Int, _ wanted: Int, _ text: String) -> String? {
        if mode == wanted { return text }
        return nil
    }

    struct Counter: View {
        let name: String
        @State private var taps = 0

        var body: some View {
            HStack {
                Text(name)
                Button("\\(taps)") { taps += 1 }
            }
        }
    }

    struct ContentView: View {
        @State private var mode = 0

        var body: some View {
            VStack {
                Button("Next") { mode = (mode + 1) % 3 }
    \(choice)
            }
        }
    }
    """
    let running = try #require(session(program))
    var outcome = running.outcome
    for _ in 0..<2 {
        outcome = running.perform(action: actionIDs(outcome)[1])
    }
    #expect(visibleTexts(outcome) == ["Next", "First", "2"])
    outcome = running.perform(action: actionIDs(outcome)[0])
    #expect(visibleTexts(outcome) == ["Next", "Second", "0"])
    outcome = running.perform(action: actionIDs(outcome)[1])
    outcome = running.perform(action: actionIDs(outcome)[0])
    #expect(visibleTexts(outcome) == ["Next", "Third", "0"])
    outcome = running.perform(action: actionIDs(outcome)[0])
    #expect(visibleTexts(outcome) == ["Next", "First", "0"])
    #expect(running.close() == LeakReport(liveObjects: 0, liveBytes: 0))
}

private func pickerProgram(_ choice: String) -> String {
    """
    import SwiftUI

    struct Pick: View {
        let mode: Int

        var body: some View {
    \(choice)
        }
    }

    struct ContentView: View {
        var body: some View {
            VStack {
                Pick(mode: 0)
                Pick(mode: 1)
                Pick(mode: 2)
                Pick(mode: 3)
            }
        }
    }
    """
}

@Test(arguments: [2, 3, 4, 7])
func everySwitchCaseHasItsOwnBranchPath(count: Int) throws {
    let cases = (0..<(count - 1)).map { "        case \($0): Text(\"Same\")" }.joined(separator: "\n")
    let picks = (0..<count).map { "            Pick(mode: \($0))" }.joined(separator: "\n")
    let program = """
    import SwiftUI

    struct Pick: View {
        let mode: Int

        var body: some View {
            switch mode {
    \(cases)
            default: Text("Same")
            }
        }
    }

    struct ContentView: View {
        var body: some View {
            VStack {
    \(picks)
            }
        }
    }
    """
    let running = try #require(session(program))
    let root = try #require(renderedView(running.outcome))
    let rows = try #require(root.views(firstViewsIndex(in: root)))
    #expect(rows.count == count)
    for (index, row) in rows.enumerated() {
        for other in rows[(index + 1)...] {
            #expect(row != other)
        }
    }
    #expect(running.close() == LeakReport(liveObjects: 0, liveBytes: 0))
}

private func firstViewsIndex(in node: ViewNode) -> Int {
    node.arguments.firstIndex { if case .views? = $0 { true } else { false } } ?? 0
}

@Test func aSwitchWithManyCasesResolvesQuickly() throws {
    let cases = (0..<20_000).map { "        case \($0): Text(\"\($0)\")" }.joined(separator: "\n")
    let program = """
    import SwiftUI

    struct ContentView: View {
        let value = 19_999

        var body: some View {
            switch value {
    \(cases)
            default: Text("Other")
            }
        }
    }
    """
    let (result, cpuTime) = compileCPUTime(program)
    #expect(cpuTime < .seconds(30))
    guard case .compiled(let compiled) = result else {
        Issue.record("the switch was rejected")
        return
    }
    let running = ProgramSession(compiled)
    let root = try #require(renderedView(running.outcome))
    #expect(texts(in: root) == ["19999"])
    #expect(running.close() == LeakReport(liveObjects: 0, liveBytes: 0))
}

@Test(arguments: ["scale * scale", "-scale * scale", "zero / zero", "1 / zero"])
func aComputedChartValueBeyondTheLimitTraps(value: String) throws {
    let program = """
    import Charts
    import SwiftUI

    struct ContentView: View {
        let scale = 100_000.0
        let zero = 0.0

        var body: some View {
            Chart {
                BarMark(x: .value("A", "a"), y: .value("B", \(value)))
            }
        }
    }
    """
    guard case .compiled(let compiled) = compileProgram(source: program) else {
        Issue.record("the program was rejected")
        return
    }
    guard case .trapped(let trap) = evaluateRootView(compiled).outcome else {
        Issue.record("the chart value reached the bridge")
        return
    }
    #expect(trap.reason == "view argument is out of range")
    #expect(trap.line == 10)
}

@Test func aDeepTernaryOfValuesResolvesWithoutOverflowing() {
    let chain = (0..<511).map { _ in "flag ? .red : " }.joined() + ".blue"
    let source = """
    import SwiftUI

    struct ContentView: View {
        let flag = false
        var body: some View {
            Text("a").foregroundStyle(\(chain))
        }
    }
    """
    guard case .compiled = compileProgram(source: source) else {
        Issue.record("the deepest allowed ternary chain was rejected")
        return
    }
}

@Test func manyDeepTernariesOfValuesResolveQuickly() {
    let chain = (0..<511).map { _ in "flag ? .red : " }.joined() + ".secondary"
    let lines = (0..<4).map { _ in "            Text(\"a\").foregroundStyle(\(chain))" }.joined(separator: "\n")
    let source = """
    import SwiftUI

    struct ContentView: View {
        let flag = false
        var body: some View {
            VStack {
    \(lines)
            }
        }
    }
    """
    let (result, cpuTime) = compileCPUTime(source)
    guard case .compiled = result else {
        Issue.record("the chains were rejected")
        return
    }
    #expect(cpuTime < .seconds(3))
}

@Test func nestedChainsOfValueTernariesDoNotOverflowTheStack() {
    var chain = ".blue"
    for _ in 0..<100 {
        chain = String(repeating: "flag ? .red : ", count: 510) + "flag ? " + chain + " : .red"
    }
    let source = """
    import SwiftUI

    struct ContentView: View {
        let flag = false
        var body: some View {
            Text("a").foregroundStyle(\(chain))
        }
    }
    """
    guard case .compiled = compileProgram(source: source) else {
        Issue.record("the nested chains were rejected")
        return
    }
}

@Test func nestedComputedValuesResolveQuickly() {
    let levels = 24
    let value = String(repeating: "Color(", count: levels) + ".red" + String(repeating: ")", count: levels)
    let source = """
    import SwiftUI

    struct ContentView: View {
        var body: some View {
            Text("a").foregroundStyle(\(value))
        }
    }
    """
    let (result, cpuTime) = compileCPUTime(source)
    guard case .compiled = result else {
        Issue.record("the nested values were rejected")
        return
    }
    #expect(cpuTime < .seconds(1))
}

@Test func aLongChainOfViewHelpersResolvesQuickly() {
    let count = 20_000
    var helpers = ""
    for index in 0..<count {
        let next = index + 1 < count ? "h\(index + 1)" : "Text(\"x\")"
        helpers += "    var h\(index): some View { \(next) }\n"
    }
    let source = """
    import SwiftUI

    struct ContentView: View {
    \(helpers)
        var body: some View { h0 }
    }
    """
    #expect(compileCPUTime(source).cpuTime < .seconds(10))
}

@Test func aClosureInsideAnOverloadTrialDoesNotBreakTheRollback() {
    let source = """
    import SwiftUI

    func f(_ g: () -> Int) -> String { "\\(g())" }
    func f(_ g: () -> String) -> String { g() }

    struct ContentView: View {
        var body: some View {
            let x = 5
            let label = f { let y = x; return y }
            Text(label)
        }
    }
    """
    guard case .compiled(let program) = compileProgram(source: source) else {
        Issue.record("expected the program to compile")
        return
    }
    #expect(program.hasRootView)
}

@Test func manyClosuresAndLetsInOneBuilderResolveQuickly() {
    let items = (0..<6_000).map { index in
        index % 2 == 0 ? "let value\(index) = \(index)\n        Text(String(value\(index) + 1))" : "Button(\"b\") { }"
    }.joined(separator: "\n        ")
    let source = """
    import SwiftUI

    struct ContentView: View {
        var body: some View {
            VStack {
            \(items)
            }
        }
    }
    """
    let (result, cpuTime) = compileCPUTime(source)
    #expect(cpuTime < .seconds(5))
    guard case .compiled = result else {
        Issue.record("expected the program to compile")
        return
    }
}

@Test func aViewPassedAsAnArgumentSuggestsAClosure() {
    let source = """
    import SwiftUI

    struct ContentView: View {
        var body: some View {
            List {
                GroupBox(label: Text("H")) {
                    Text("a")
                }
            }
        }
    }
    """
    guard case .rejected(let diagnostics) = compileProgram(source: source) else {
        Issue.record("expected a rejection")
        return
    }
    #expect(diagnostics.contains { $0.item == "view Text passed as an argument" && $0.alternative?.contains("GroupBox { ... } label: { Text(...) }") == true })
}

@Test func aViewOutsideAViewBuilderStillSuggestsTheBody() {
    let source = """
    import SwiftUI

    struct ContentView: View {
        var body: some View {
            List {
                GroupBox(label: Text("H")) { Text("a") }
            }
        }
    }

    func make() -> Int {
        let t = Image(systemName: "a")
        return 1
    }
    """
    guard case .rejected(let diagnostics) = compileProgram(source: source) else {
        Issue.record("expected a rejection")
        return
    }
    #expect(diagnostics.contains { $0.item == "view Text passed as an argument" && $0.line == 6 })
    #expect(diagnostics.contains { $0.item == "view Image outside a view builder" && $0.line == 12 })
}


private let numberBindingProgram = """
import SwiftUI

struct ContentView: View {
    @State private var volume = 0.5
    @State private var count = 3

    var body: some View {
        VStack {
            Slider(value: $volume, in: 0...1)
            Stepper("Count", value: $count, in: 0...10)
            Text("\\(volume) \\(count)")
        }
    }
}
"""

@Test func numberBindingWritesReachTheState() throws {
    let running = try #require(session(numberBindingProgram))
    #expect(bindings(running.outcome) == [.doubleBinding(0, 0.5), .intBinding(1, 3)])
    running.write(binding: 0, .double(0.75))
    running.write(binding: 1, .int(4))
    #expect(bindings(running.outcome) == [.doubleBinding(0, 0.75), .intBinding(1, 4)])
    running.write(binding: 0, .int(1))
    running.write(binding: 1, .double(2))
    #expect(bindings(running.outcome) == [.doubleBinding(0, 0.75), .intBinding(1, 4)])
    #expect(trapReason(running.outcome) == nil)
    #expect(running.close() == LeakReport(liveObjects: 0, liveBytes: 0))
}

@Test func aNumberBindingBeyondTheViewLimitTraps() throws {
    let running = try #require(session(numberBindingProgram))
    running.write(binding: 1, .int(2_000_000_000))
    #expect(trapReason(running.outcome) == "view argument is out of range")
    let doubles = try #require(session(numberBindingProgram))
    doubles.write(binding: 0, .double(-1e10))
    #expect(trapReason(doubles.outcome) == "view argument is out of range")
    #expect(running.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    #expect(doubles.close() == LeakReport(liveObjects: 0, liveBytes: 0))
}

@Test func aComputedRangeBoundBeyondTheViewLimitTraps() {
    let source = """
    import SwiftUI

    struct ContentView: View {
        @State private var volume = 0.5
        let top = 1e9

        var body: some View {
            Slider(value: $volume, in: 0...top * 2)
        }
    }
    """
    guard case .compiled(let compiled) = compileProgram(source: source) else {
        Issue.record("the program was rejected")
        return
    }
    guard case .trapped(let trap) = evaluateRootView(compiled).outcome else {
        Issue.record("the range bound reached the bridge")
        return
    }
    #expect(trap.reason == "view argument is out of range")
}

@Test(arguments: ["high...low", "low / low...high"])
func anInvertedRangeArgumentTrapsLikeSwift(range: String) {
    let source = """
    import SwiftUI

    struct ContentView: View {
        @State private var volume = 0.5
        let low = 0.0
        let high = 1.0

        var body: some View {
            Slider(value: $volume, in: \(range))
        }
    }
    """
    guard case .compiled(let compiled) = compileProgram(source: source) else {
        Issue.record("the program was rejected")
        return
    }
    guard case .trapped(let trap) = evaluateRootView(compiled).outcome else {
        Issue.record("the inverted range reached the bridge")
        return
    }
    #expect(trap.reason == "range requires lowerBound <= upperBound")
    #expect(trap.line == 9)
}

@Test(arguments: [
    ("@State private var n = 2_000_000_000", "Stepper(\"s\", value: $n)"),
    ("@State private var v = 0.0 / 0.0", "Slider(value: $v)"),
    ("@State private var n = 0\n    let top = 1_000_000_000", "Stepper(\"s\", value: $n, in: 0...top + 1)"),
])
func numberControlArgumentsBeyondTheLimitTrapOnTheFirstRender(declaration: String, control: String) {
    let source = """
    import SwiftUI

    struct ContentView: View {
        \(declaration)

        var body: some View {
            \(control)
        }
    }
    """
    guard case .compiled(let compiled) = compileProgram(source: source) else {
        Issue.record("the program was rejected")
        return
    }
    guard case .trapped(let trap) = evaluateRootView(compiled).outcome else {
        Issue.record("the value reached the bridge")
        return
    }
    #expect(trap.reason == "view argument is out of range")
}

@Test func anUnknownStyleIsNamedAtItsOwnPositionWithTheChoices() {
    let source = """
    import SwiftUI

    struct ContentView: View {
        var body: some View {
            Button("S") { }.buttonStyle(
                .fancy
            )
        }
    }
    """
    guard case .rejected(let diagnostics) = compileProgram(source: source) else {
        Issue.record("expected a rejection")
        return
    }
    let found = diagnostics.first { $0.item == "style .fancy" }
    #expect(found?.line == 6)
    #expect(found?.column == 13)
    #expect(found?.alternative?.hasPrefix("use one of .accessoryBar") == true)
}

@Test func aWrongStyleLabelNamesTheLabelsThatExist() {
    let source = """
    import SwiftUI

    struct ContentView: View {
        var body: some View {
            Button("S") { }.buttonStyle(style: .bordered)
        }
    }
    """
    guard case .rejected(let diagnostics) = compileProgram(source: source) else {
        Issue.record("expected a rejection")
        return
    }
    #expect(diagnostics.contains { $0.item == "buttonStyle with arguments (style:)" && $0.alternative == "use the labels of one of (_:)" })
    #expect(!diagnostics.contains { $0.item.hasPrefix("style ") })
}

@Test(arguments: [
    ("struct Item: Identifiable {\n    let name: Int\n}", "Item(name: 1)"),
    ("struct Item: Identifiable {\n    let id: Double\n}", "Item(id: 1)"),
])
func aFailedIdentifiableConformanceGivesOneDiagnosticForEach(declaration: String, value: String) {
    let source = """
    import SwiftUI

    \(declaration)

    struct ContentView: View {
        let items = [\(value)]

        var body: some View {
            ForEach(items) { item in
                Text("a")
            }
        }
    }
    """
    guard case .rejected(let diagnostics) = compileProgram(source: source) else {
        Issue.record("expected a rejection")
        return
    }
    #expect(diagnostics.count == 1)
    #expect(diagnostics.first?.line == 3)
}

@Test(arguments: [
    ("struct Item {\n    let id: Int\n}", "[Item(id: 1)]", "add id: \\.field, or make the type Identifiable"),
    ("enum Shade {\n    case light\n}", "[Shade.light]", "add id: \\.self"),
    ("enum Shade {\n    case light(Int)\n}", "[Shade.light(1)]", "loop over the indices: List(values.indices, id: \\.self)"),
    ("struct Unused {}", "[1.5]", "add id: \\.self"),
])
func forEachWithoutAnIDSuggestsAFixForTheElementType(declaration: String, items: String, alternative: String) {
    let source = """
    import SwiftUI

    \(declaration)

    struct ContentView: View {
        var body: some View {
            List(\(items)) { item in
                Text("a")
            }
        }
    }
    """
    guard case .rejected(let diagnostics) = compileProgram(source: source) else {
        Issue.record("expected a rejection")
        return
    }
    #expect(diagnostics.contains { $0.item == "List without id:" && $0.alternative == alternative })
}

@Test(arguments: [
    ("List([1, 2], foo: 1) { item in Text(\"a\") }", "List argument foo"),
    ("List([1, 2], id: \\.self) { a, b in Text(\"a\") }", "List content takes 2 parameters, expected 1"),
    ("List([\"a\"], id: \\.count.bitWidth) { item in Text(item) }", "List id \\.count.bitWidth, because of Int.bitWidth"),
    ("List(5, id: \\.self) { item in Text(\"a\") }", "List over integer literal"),
])
func listOverDataNamesListInEveryDiagnostic(view: String, item: String) {
    let source = """
    import SwiftUI

    struct ContentView: View {
        var body: some View {
            \(view)
        }
    }
    """
    guard case .rejected(let diagnostics) = compileProgram(source: source) else {
        Issue.record("expected a rejection")
        return
    }
    #expect(diagnostics.contains { $0.item == item }, "\(diagnostics.map(\.item))")
}

@Test func aColorChainBuiltInALoopStopsAtTheViewDepthLimitWithoutCrashing() throws {
    let source = """
    import SwiftUI

    func faded(_ steps: Int) -> Color {
        var tint: Color = .blue
        for _ in 0..<steps {
            tint = tint.opacity(0.999)
        }
        return tint
    }

    struct ContentView: View {
        var body: some View {
            Rectangle().fill(faded(200)).frame(width: 40, height: 40)
        }
    }
    """
    guard case .compiled(let compiled) = compileProgram(source: source) else {
        Issue.record("program was rejected")
        return
    }
    let result = evaluateRootView(compiled)
    guard case .trapped(let trap) = result.outcome else {
        Issue.record("expected the view depth limit to stop the tree")
        return
    }
    #expect(trap.reason.contains("view tree is too large"))
    #expect(result.leftover == LeakReport(liveObjects: 0, liveBytes: 0))
}

@Test func genericViewsNestedDeepRenderAndOneThatContainsItselfStops() throws {
    let card = """
    struct Card<Content: View>: View {
        let depth: Int
        @ViewBuilder let content: () -> Content

        var body: some View {
            VStack {
                Text("\\(depth)")
                content()
            }
        }
    }
    """
    let nested = (0..<40).map { "Card(depth: \($0)) {" }.joined(separator: " ") + " Text(\"deep\") " + String(repeating: "}", count: 40)
    let deep = "import SwiftUI\n\n\(card)\n\nstruct ContentView: View {\n    var body: some View {\n        \(nested)\n    }\n}\n"
    guard case .compiled(let compiled) = compileProgram(source: deep) else {
        Issue.record("nested generic views were rejected")
        return
    }
    let rendered = evaluateRootView(compiled)
    guard case .rendered = rendered.outcome else {
        Issue.record("nested generic views did not render: \(rendered.outcome)")
        return
    }
    let recursive = """
    import SwiftUI

    struct Card<Content: View>: View {
        let depth: Int
        @ViewBuilder let content: () -> Content

        var body: some View {
            VStack {
                content()
                Card(depth: depth + 1) { content() }
            }
        }
    }

    struct ContentView: View {
        var body: some View {
            Card(depth: 0) { Text("again") }
        }
    }
    """
    guard case .compiled(let selfContaining) = compileProgram(source: recursive) else {
        Issue.record("a generic view containing itself was rejected")
        return
    }
    let result = evaluateRootView(selfContaining)
    guard case .trapped(let trap) = result.outcome else {
        Issue.record("expected the view tree limit to stop a generic view that contains itself")
        return
    }
    #expect(trap.reason.contains("view tree is too large"))
    #expect(result.leftover == LeakReport(liveObjects: 0, liveBytes: 0))
}

@Test func aColorChainFromAVariableCountsTowardTheViewDepthLimit() {
    let chain = String(repeating: ".opacity(1)", count: 120)
    let padding = String(repeating: ".padding()", count: 12)
    let source = """
    import SwiftUI

    struct ContentView: View {
        let tint: Color = .blue

        var body: some View {
            Text("A")
                .foregroundColor(tint\(chain))
                \(padding)
        }
    }
    """
    guard case .rejected(let diagnostics) = compileProgram(source: source) else {
        Issue.record("expected the view depth limit")
        return
    }
    #expect(diagnostics.contains { $0.item == "view expression is nested too deeply" })
}

@Test func anUnknownColorMethodIsReportedByName() {
    let source = """
    import SwiftUI

    let tint: Color = .blue
    let lighter = tint.lighter(by: 2)
    """
    guard case .rejected(let diagnostics) = compileProgram(source: source) else {
        Issue.record("expected a rejection")
        return
    }
    #expect(diagnostics.map(\.item) == ["Color.lighter"])
}

@Test func printingAnArrayOfColorsGivesNoFieldAdvice() {
    let source = """
    import SwiftUI

    let palette: [Color] = [.red]
    print(palette)
    """
    guard case .rejected(let diagnostics) = compileProgram(source: source) else {
        Issue.record("expected a rejection")
        return
    }
    #expect(diagnostics.map(\.item) == ["printing [Color]"])
    #expect(diagnostics.allSatisfy { $0.alternative == nil })
}

@Test func nestedOpacityModifiersResolveQuickly() {
    var view = "Text(\"x\")"
    for _ in 0..<40 {
        view = "Row(title: \"r\") { }.opacity(0.9).overlay { \(view) }"
    }
    let source = """
    import SwiftUI

    struct Row: View {
        let title: String
        let action: () -> Void

        var body: some View {
            Text(title)
        }
    }

    struct ContentView: View {
        var body: some View {
            \(view)
        }
    }
    """
    let (result, cpuTime) = compileCPUTime(source)
    guard case .compiled = result else {
        Issue.record("the nested views were rejected")
        return
    }
    #expect(cpuTime < .seconds(1))
}

@Test(arguments: [
    "enum E: String {\n    case a(Int)\n}\nprint(E.a(1).rawValue)",
    "enum E: Int {\n    case a = (1)\n}\nprint(E.a.rawValue)",
    "enum E: Int {\n    case a = 1\n    case b = 1\n}\nprint(E.a.rawValue)",
    "enum E: Int {\n    case a = 9223372036854775807, b\n}\nprint(E.a.rawValue)",
    "enum E: Int {\n    case a = 0x1_0000_0000_0000_0000_0000\n}\nprint(E.a.rawValue)",
    "enum E: Double {\n    case a\n}\nprint(E.a.rawValue)",
    "struct Base {}\nenum E: Base {\n    case a = 1\n}",
    "import SwiftUI\nenum Tab: Identifiable {\n    case home\n}\nstruct ContentView: View {\n    var body: some View {\n        ForEach([Tab.home]) { tab in Text(\"t\") }\n    }\n}",
])
func aFailedEnumConformanceGivesOneDiagnostic(source: String) {
    guard case .rejected(let diagnostics) = compileProgram(source: source) else {
        Issue.record("expected a rejection")
        return
    }
    #expect(diagnostics.count == 1, "\(diagnostics)")
}

@Test func manyUsesOfAllCasesStayCheap() {
    let cases = (0..<2000).map { "case c\($0)" }.joined(separator: "\n    ")
    let uses = String(repeating: "_ = E.allCases.count\n", count: 2000)
    let source = "enum E: CaseIterable {\n    \(cases)\n}\n\(uses)"
    let (result, cpuTime) = compileCPUTime(source)
    guard case .compiled = result else {
        Issue.record("the program was rejected")
        return
    }
    #expect(cpuTime < .seconds(2))
}

@Test func nestedClosuresWithIfBodiesResolveInLinearTime() throws {
    let depth = 40
    let nested = String(repeating: "{ if flag { ", count: depth) + "print(1)" + String(repeating: " } else { print(0) } }()", count: depth)
    let program = "let flag = true\nlet run = { if flag { \(nested) } else { print(0) } }\nrun()\n"
    let start = ContinuousClock.now
    let result = runProgram(source: program)
    #expect(ContinuousClock.now - start < .seconds(2))
    guard case .completed = result.outcome else {
        Issue.record("the program did not complete")
        return
    }
    #expect(result.output == "1\n")
}

@Test(arguments: [
    "Text(\"a\").swipeActionsContainer()",
    "TextField(\"t\", text: $name).textFieldStyle(.bordered)",
    "TextField(\"t\", text: $name).textInputBorderShape(.capsule)",
    "ArrangementView { Text(\"a\") } secondary: { Text(\"b\") }",
    "Text(\"a\").clipShape(.textInputBorder)",
    "Text(\"a\").contentMargins(for: .container)",
])
func anAPINewerThanTheSystemIsRejected(view: String) throws {
    let program = """
    import SwiftUI
    struct ContentView: View {
        @State private var name = ""
        var body: some View {
            \(view)
        }
    }
    """
    guard case .rejected(let diagnostics) = compileProgram(source: program, system: SystemVersion(26, 0)) else {
        Issue.record("expected a rejection on system 26.0")
        return
    }
    #expect(diagnostics.count == 1)
    #expect(diagnostics.first?.code == .newerThanSystem)
    #expect(diagnostics.first?.line == 5)
    guard SystemVersion.current >= SystemVersion(27, 1) else { return }
    guard case .compiled = compileProgram(source: program) else {
        Issue.record("expected this system to accept it")
        return
    }
}

@Test func aDefaultValueThatReachesItselfTwiceIsReportedOnce() throws {
    let program = """
    func f(_ x: Int = f() + f()) -> Int { x }
    print(f())
    """
    guard case .rejected(let diagnostics) = runProgram(source: program).outcome else {
        Issue.record("expected a rejection")
        return
    }
    #expect(diagnostics.count == 1)
}

@Test func pairsThatContainThemselvesAreRejectedWithoutACrash() throws {
    let program = """
    let run = {
        var xs = []
        xs = xs.enumerated().map { $0 }
        var ys = []
        ys = ys.enumerated().map { $0 }
        xs = ys
    }
    var first = []
    first = first.enumerated().map { $0 }
    var second = []
    second = second.enumerated().map { $0 }
    first = second
    """
    guard case .rejected(let diagnostics) = runProgram(source: program).outcome else {
        Issue.record("expected a rejection")
        return
    }
    #expect(!diagnostics.isEmpty)
}

@Test func randomUUIDsHaveVersionFourAndTheRFCVariant() {
    let source = "import SwiftUI\nfor _ in 0..<64 {\n    print(UUID().uuidString)\n}\n"
    let result = runProgram(source: source)
    let lines = result.output.split(separator: "\n").map { Array($0) }
    #expect(lines.count == 64)
    for line in lines {
        #expect(line.count == 36)
        #expect(line.count == 36 && line[14] == "4")
        #expect(line.count == 36 && "89AB".contains(line[19]))
    }
    #expect(Set(lines.map { String($0) }).count == 64)
}

@Test func unboundedUUIDArrayStopsAtTheMemoryLimit() {
    let source = "import SwiftUI\nvar ids = [UUID()]\nwhile true { ids.append(UUID()) }"
    let result = runProgram(source: source, limits: ResourceLimits(maximumHeapBytes: 1 << 20))
    guard case .trapped(let trap) = result.outcome else {
        Issue.record("expected a trap, got \(result.outcome)")
        return
    }
    #expect(trap.reason == "memory limit exceeded")
}

@Test func deeplyNestedEqualityStopsAtTheCallDepthLimit() {
    let source = """
    struct Node: Equatable {
        var children: [Node]
    }

    var first = Node(children: [])
    var second = Node(children: [])
    for _ in 0..<200_000 {
        first = Node(children: [first])
        second = Node(children: [second])
    }
    print(first == second)
    """
    let result = runProgram(source: source)
    guard case .trapped(let trap) = result.outcome else {
        Issue.record("expected a trap, got \(result.outcome)")
        return
    }
    #expect(trap.reason == "call depth limit exceeded")
}

@Test(arguments: [
    ("HStack(alignment: alignment) { Text(\"a\") }", "argument alignment: alignment of HStack", 7, 27),
    ("Text(\"a\").scrollIndicatorsFlash(trigger: flag)", "argument trigger: flag of scrollIndicatorsFlash, which an overload the engine does not support yet could take", 7, 50),
    ("LinearGradient(stops: [], startPoint: .top, endPoint: .bottom)", "argument stops: [] of LinearGradient, whose type the engine does not support yet", 7, 31),
    ("Text(\"a\").padding(top: 4)", "padding with arguments (top:)", 7, 9),
])
func aRejectedViewCallNamesTheArgumentNoOverloadTakes(call: String, item: String, line: Int, column: Int) {
    let source = """
    import SwiftUI

    struct ContentView: View {
        let alignment: HorizontalAlignment = .leading
        let flag = true
        var body: some View {
            \(call)
        }
    }
    """
    guard case .rejected(let diagnostics) = compileProgram(source: source) else {
        Issue.record("expected a rejection")
        return
    }
    #expect(diagnostics.contains { $0.item == item && $0.line == line && $0.column == column }, "\(diagnostics.map { "\($0.line):\($0.column) \($0.item)" })")
}

@Test(arguments: [
    ("MultiDatePicker(\"a\", selection: .constant([]))", "view MultiDatePicker, which the engine does not support yet", "DatePicker"),
])
func viewsLeftForLaterAreNamedWithAnAlternative(call: String, item: String, alternative: String) {
    let source = """
    import SwiftUI

    struct ContentView: View {
        var body: some View {
            \(call)
        }
    }
    """
    guard case .rejected(let diagnostics) = compileProgram(source: source) else {
        Issue.record("expected a rejection")
        return
    }
    #expect(diagnostics.contains { $0.code == .unsupportedType && $0.item == item && $0.alternative?.contains(alternative) == true })
}

private let animatedActionsProgram = """
import SwiftUI

struct ContentView: View {
    @State private var count = 0

    var body: some View {
        VStack {
            Button("Plain \\(count)") { count += 1 }
            Button("Animated") { withAnimation(.easeIn(duration: 2)) { count += 1 } }
            Button("Default") { withAnimation { count += 1 } }
            Button("None") { withAnimation(nil) { count += 1 } }
            Button("Nested") {
                withAnimation(.linear) {
                    withAnimation(.spring) { count += 1 }
                }
            }
        }
    }
}
"""

@Test func anActionReportsTheAnimationItsChangesRanIn() throws {
    let running = try #require(session(animatedActionsProgram))
    var transactions: [BatchTransaction] = []
    for index in 0..<5 {
        running.perform(action: actionIDs(running.outcome)[index])
        transactions.append(running.takeTransaction())
    }
    #expect(transactions[0] == .plain)
    guard case .animation(let animated?) = transactions[1], case .animation(let fallback?) = transactions[2],
          case .animation(let nested?) = transactions[4] else {
        Issue.record("an animated action reported \(transactions)")
        return
    }
    #expect(animated != fallback)
    #expect(transactions[3] == .animation(nil))
    #expect(nested.staticValue != nil)
    #expect(running.takeTransaction() == .plain)
    #expect(running.close() == LeakReport(liveObjects: 0, liveBytes: 0))
}

@Test(arguments: ["2e9", "Double.nan", "-Double.infinity"])
func aComputedRotationAxisNumberBeyondTheLimitTraps(number: String) throws {
    let source = """
    import SwiftUI

    struct ContentView: View {
        @State private var tilt = \(number)

        var body: some View {
            Text("a").rotation3DEffect(.degrees(30), axis: (x: tilt, y: 0, z: 1))
        }
    }
    """
    guard case .compiled(let compiled) = compileProgram(source: source) else {
        Issue.record("the program was rejected")
        return
    }
    let running = ProgramSession(compiled)
    #expect(trapReason(running.outcome) == "view argument is out of range")
    _ = running.close()
}

private let engineTargets = [
    "PaperPlane", "Engine", "EngineSwiftUI", "EngineVM", "EngineResolve", "EngineCompile", "EngineBytecode", "EngineIR", "EngineParse", "EngineDiagnostics",
]

private let foundationTypesWithTheNSPrefix: Set<String> = ["NSString", "NSNumber", "NSDecimalNumber", "NSAttributedString", "NSObject", "NSNull", "NSLock", "NSError", "NSLocalizedDescriptionKey", "NSCocoaErrorDomain", "NSURLAuthenticationMethodServerTrust", "NSURLAuthenticationMethodHTTPBasic", "NSURLAuthenticationMethodHTTPDigest", "NSURLAuthenticationMethodDefault"]

private func codeOutsideStringLiterals(_ line: Substring) -> String {
    line.replacingOccurrences(of: #""(?:[^"\\]|\\.)*""#, with: "\"\"", options: .regularExpression)
}

private func appKitUses(in line: Substring) -> [String] {
    let code = codeOutsideStringLiterals(line)
    var found: [String] = []
    if code.range(of: #"^\s*import\s+(AppKit|Cocoa)\b"#, options: .regularExpression) != nil {
        found.append("import")
    }
    let tokens = code.split { !$0.isLetter && !$0.isNumber && $0 != "_" }
    for token in tokens {
        let name = String(token)
        if name.hasPrefix("NS"), name.dropFirst(2).first?.isUppercase == true, !foundationTypesWithTheNSPrefix.contains(name) {
            found.append(name)
        }
        if name == "nsColor" || name == "nsImage" || name == "nsFont" {
            found.append(name)
        }
    }
    return found
}

@Test func engineTargetsDoNotImportHostsOrTestTools() throws {
    let hostImport = try Regex(#"(?m)^[^\n/]*\bimport\s+(?:(?:class|struct|enum|func|let|var|protocol|typealias)\s+)?(PaperPlaneShowcase|PaperPlaneHost|paperplane|EngineHarness|ViewSnapshot|IOSDriver)(?=[\s.;/]|$)"#)
    #expect("import EngineHarness".contains(hostImport))
    #expect("@_exported import struct ViewSnapshot.LiveSnapshot".contains(hostImport))
    #expect(!"import PaperPlane".contains(hostImport))
    for target in engineTargets {
        let directory = repositoryRoot.appending(path: "Sources/\(target)")
        let files = try FileManager.default.subpathsOfDirectory(atPath: directory.path).filter { $0.hasSuffix(".swift") }
        #expect(!files.isEmpty)
        for file in files {
            let source = try String(contentsOf: directory.appending(path: file), encoding: .utf8)
            #expect(!source.contains(hostImport), "Host dependency in \(target)/\(file)")
        }
    }
}

@Test func engineTargetsStayFreeOfAppKit() throws {
    var offenders: [String] = []
    for target in engineTargets {
        let directory = repositoryRoot.appending(path: "Sources/\(target)")
        let files = (FileManager.default.enumerator(at: directory, includingPropertiesForKeys: nil)?.compactMap { $0 as? URL } ?? [])
            .filter { $0.pathExtension == "swift" }
        #expect(!files.isEmpty, "no sources found for \(target)")
        for file in files {
            let source = try String(contentsOf: file, encoding: .utf8)
            for (number, line) in source.split(separator: "\n", omittingEmptySubsequences: false).enumerated() {
                for use in appKitUses(in: line) {
                    offenders.append("\(target)/\(file.lastPathComponent):\(number + 1) \(use)")
                }
            }
        }
    }
    #expect(offenders.isEmpty, "AppKit in an engine target: \(offenders.joined(separator: ", "))")
}

@Test func theAppKitCheckFindsAppKitUses() {
    #expect(appKitUses(in: "import AppKit") == ["import"])
    #expect(appKitUses(in: "    .background(Color(nsColor: .windowBackgroundColor))") == ["nsColor"])
    #expect(appKitUses(in: "let view = NSView()") == ["NSView"])
    #expect(appKitUses(in: "let label = \"NSView nsColor\"").isEmpty)
    #expect(appKitUses(in: "let text: NSString = \"\"").isEmpty)
}

@Test func manySiblingDefersAreRejectedQuickly() {
    let defers = String(repeating: "    defer {}\n", count: 20_000)
    let source = "func f() -> Int {\n\(defers)    return 1\n}\nprint(f())"
    let (result, cpuTime) = compileCPUTime(source)
    #expect(cpuTime < .seconds(2))
    guard case .rejected(let diagnostics) = result else {
        Issue.record("expected a diagnostic for 20,000 defers")
        return
    }
    #expect(diagnostics.first?.code == .unsupportedSyntax)
}

@Test func defersCopiedToManyExitsAreRejectedQuickly() {
    let defers = String(repeating: "    defer { print(1) }\n", count: 2_000)
    let exits = String(repeating: "    if flag { return 0 }\n", count: 2_000)
    let source = "let flag = false\nfunc f() -> Int {\n\(defers)\(exits)    return 1\n}\nprint(f())"
    let (result, cpuTime) = compileCPUTime(source)
    #expect(cpuTime < .seconds(4))
    guard case .rejected(let diagnostics) = result else {
        Issue.record("expected a diagnostic for defers copied to 2,000 exits")
        return
    }
    #expect(diagnostics.first?.code == .unsupportedSyntax)
}

@Test func aFewDefersBeforeManyExitsStillCompile() {
    let exits = String(repeating: "    if flag { return 0 }\n", count: 200)
    let source = "let flag = false\nfunc f() -> Int {\n    defer { print(1) }\n    defer { print(2) }\n\(exits)    return 1\n}\nprint(f())"
    guard case .compiled = compileProgram(source: source) else {
        Issue.record("expected two defers before 200 exits to compile")
        return
    }
}

@Test func aLargeDeferCopiedToManyExitsIsRejected() {
    let body = String(repeating: "print(1); ", count: 200)
    let exits = String(repeating: "    if flag { return 0 }\n", count: 200)
    let source = "let flag = false\nfunc f() -> Int {\n    defer { \(body) }\n\(exits)    return 1\n}\nprint(f())"
    guard case .rejected(let diagnostics) = compileProgram(source: source) else {
        Issue.record("expected a diagnostic for a defer copied 201 times")
        return
    }
    #expect(diagnostics.first?.code == .unsupportedSyntax)
    #expect(diagnostics.first?.line == 3)
}

private func linkProgram(label inner: String) -> String {
    """
    import SwiftUI

    struct Inner: View {
        var body: some View {
            \(inner)
        }
    }

    struct ContentView: View {
        var body: some View {
            NavigationStack {
                NavigationLink {
                    Text("Detail")
                } label: {
                    Inner()
                }
            }
        }
    }
    """
}

@Test func aButtonInsideALinkLabelRendersButALinkInsideOneTraps() throws {
    let button = try #require(session(linkProgram(label: "Button(\"Boost\") { }")))
    guard case .rendered = button.outcome else {
        Issue.record("a Button in a link's label did not render: \(button.outcome)")
        return
    }
    #expect(button.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    for inner in ["NavigationLink(\"Inner\") { Text(\"Other\") }"] {
        let nested = try #require(session(linkProgram(label: inner)), "\(inner)")
        guard case .trapped(let trap) = nested.outcome else {
            Issue.record("\(inner): expected a trap, got \(nested.outcome)")
            continue
        }
        #expect(trap.cause == .nestedButton, "\(inner)")
        #expect(nested.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }
}

@Test func methodReferencesCompileInTimeLinearInTheSource() {
    var source = "import SwiftUI\n\n"
    var index = 0
    while source.utf8.count < 1_000_000 {
        source += "let a\(index) = [1].map(String.init)\n"
        index += 1
    }
    let (result, elapsed) = compileCPUTime(source)
    if case .rejected(let found) = result {
        Issue.record("rejected: \(found.prefix(2))")
    }
    #expect(elapsed < .seconds(20), "\(index) references took \(elapsed)")
}

private func extremeCallSource(_ name: String, arguments: Int) -> String {
    "print(\(name)(" + String(repeating: "1, ", count: arguments - 1) + "1))"
}

@Test(arguments: ["min", "max"])
func aHugeArgumentListOfMinOrMaxIsRejectedWithATypedDiagnostic(name: String) {
    let source = extremeCallSource(name, arguments: 200_000)
    guard case .rejected(let checked) = compileProgram(source: source, platform: .macOS) else {
        Issue.record("expected the check to reject \(name) with 200000 arguments")
        return
    }
    #expect(checked.first?.code == .unsupportedSyntax)
    #expect(checked.first?.line == 1)
    guard case .rejected(let ran) = runProgram(source: source).outcome else {
        Issue.record("expected the run to reject \(name) with 200000 arguments")
        return
    }
    #expect(ran.first?.code == .unsupportedSyntax)
}

@Test(arguments: ["min", "max"])
func minOrMaxAtTheArgumentLimitStillRuns(name: String) {
    let result = runProgram(source: extremeCallSource(name, arguments: 128))
    guard case .completed = result.outcome else {
        Issue.record("expected \(name) with 128 arguments to run, got \(result.outcome)")
        return
    }
    #expect(result.output == "1\n")
}

private func nestedExtremeSource(name: String, levels: Int, arguments: Int, innerFirst: Bool) -> String {
    let filler = String(repeating: ", 1", count: arguments - 1)
    var call = "1"
    for _ in 0..<levels {
        call = innerFirst ? "\(name)(\(call)\(filler))" : "\(name)(1, \(call)\(filler.dropFirst(3)))"
    }
    return "print(\(call))"
}

@Test(arguments: [(94, 128, true), (90, 128, true), (30, 128, true), (60, 20, true), (127, 128, false), (127, 2, false)])
func nestedMinAndMaxCallsCompleteOrHitTheParserNestingLimit(levels: Int, arguments: Int, completes: Bool) {
    for (name, innerFirst) in [("min", true), ("max", true), ("min", false), ("max", false)] {
        let source = nestedExtremeSource(name: name, levels: levels, arguments: arguments, innerFirst: innerFirst)
        let result = runProgram(source: source)
        let label = "\(name) \(levels)x\(arguments) inner first \(innerFirst)"
        switch result.outcome {
        case .completed:
            #expect(completes, "\(label) completed")
            #expect(result.output == "1\n", "\(label)")
        case .rejected(let found):
            #expect(!completes, "\(label) was rejected")
            #expect(found.first?.code == .syntaxError, "\(label)")
            #expect(found.first?.item.contains("nesting") == true, "\(label)")
        case .trapped(let trap):
            Issue.record("\(label) trapped: \(trap.reason)")
        }
    }
}

private let scrollsToTextIDs = [
    """
    import SwiftUI

    struct ContentView: View {
        let letters = Array("abcdefghijklmnopqrstuvwxyz")

        var body: some View {
            ScrollViewReader { proxy in
                ScrollView {
                    VStack {
                        ForEach(letters, id: \\.self) { letter in
                            Text(String(letter)).frame(height: 60)
                        }
                    }
                }
                Button("Go") { proxy.scrollTo(letters[20], anchor: .top) }
            }
            .frame(width: 200, height: 240)
        }
    }
    """,
    """
    import SwiftUI

    struct ContentView: View {
        let words = "one two three four five six".split(separator: " ")

        var body: some View {
            ScrollViewReader { proxy in
                ScrollView {
                    VStack {
                        ForEach(words, id: \\.self) { word in
                            Text(word).frame(height: 60)
                        }
                    }
                }
                Button("Go") { proxy.scrollTo(words[4]) }
            }
        }
    }
    """,
]

@Test(arguments: scrollsToTextIDs)
func scrollingToACharacterOrSubstringIDLeaksNothing(source: String) throws {
    let program = try #require(session(source))
    guard case .rendered = program.outcome else {
        Issue.record("expected the view to render, got \(program.outcome)")
        return
    }
    program.perform(action: firstAction(program))
    #expect(program.failure == nil)
    if case .trapped(let trap) = program.outcome {
        Issue.record("trapped: \(trap.reason)")
    }
    #expect(program.close() == LeakReport(liveObjects: 0, liveBytes: 0))
}
