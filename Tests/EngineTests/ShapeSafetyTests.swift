@testable import Engine
import EngineBytecode
import EngineVM
import Testing

private let failingShapes = """
import SwiftUI

struct Broken: Shape {
    var values: [Double]

    func path(in rect: CGRect) -> Path {
        let scratch = Array(repeating: 2.5, count: 200_000)
        return Path(CGRect(x: 0, y: 0, width: values[3] + scratch[0], height: rect.height))
    }
}

struct ContentView: View {
    @State private var count = 0

    var body: some View {
        VStack {
            Button("Count") {
                let held = Array(repeating: 1.5, count: 50_000)
                var total = 0.0
                for step in 0..<400 {
                    total += held[step]
                }
                count += 1
                print("finished", count, total)
            }
            Broken(values: [1]).fill(.red)
        }
    }
}
"""

private func customShapeActions(in node: ViewNode) -> [Int] {
    var found: [Int] = []
    func visit(_ node: ViewNode) {
        if node.api == customShapeViewAPI { found.append(node.action(0)) }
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

private func firstShapeButton(in node: ViewNode) -> Int? {
    var found: Int?
    func visit(_ node: ViewNode) {
        guard found == nil else { return }
        if node.api != customShapeViewAPI {
            for argument in node.arguments {
                if case .action(let id)? = argument {
                    found = id
                    return
                }
            }
        }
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

private let rect = ShapeRect(x: 0, y: 0, width: 10, height: 20)

private func startedMachine(_ compiled: CompiledProgram, limits: ResourceLimits = ResourceLimits()) -> (Machine, ViewNode)? {
    let machine = Machine(program: compiled.program, limits: limits)
    guard case .completed = machine.run(), let root = machine.rootViewFunction else {
        machine.releaseAllValues()
        return nil
    }
    if let setup = machine.rootSetupFunction {
        machine.beginCall(function: setup)
        _ = machine.run()
    }
    machine.beginCall(function: root)
    _ = machine.run()
    guard let node = machine.takeViewResult() else {
        machine.releaseAllValues()
        return nil
    }
    return (machine, node)
}

private func compiledFailingShapes() -> CompiledProgram? {
    guard case .compiled(let compiled) = compileProgram(source: failingShapes) else { return nil }
    return compiled
}

@Test func aTrapInAShapeStopsTheProgramWithThatTrap() throws {
    let compiled = try #require(compiledFailingShapes())
    let session = ProgramSession(compiled)
    defer { _ = session.close() }
    guard case .rendered(let node) = session.outcome else {
        Issue.record("no view")
        return
    }
    let broken = try #require(customShapeActions(in: node).first)
    #expect(session.shapePath(action: broken, fingerprint: 0, in: rect).isEmpty)
    #expect(session.failure?.reason == .indexOutOfRange)
    guard case .trapped = session.perform(action: try #require(firstShapeButton(in: node))) else {
        Issue.record("the program kept running after its shape trapped")
        return
    }
}

@Test func aTrapInAShapeReleasesWhatItsFramesHeld() throws {
    let compiled = try #require(compiledFailingShapes())
    let (machine, node) = try #require(startedMachine(compiled))
    defer { machine.releaseAllValues() }
    let broken = try #require(customShapeActions(in: node).first)
    let before = machine.heapStatistics.liveBytes
    guard case .failed(let trap) = machine.shapePath(action: broken, in: rect) else {
        Issue.record("the shape drew")
        return
    }
    #expect(trap?.reason == .indexOutOfRange)
    #expect(machine.heapStatistics.liveBytes == before)
}

@Test func aTrapInAShapeWhileAnActionIsPausedReleasesWhatTheShapeHeld() throws {
    let compiled = try #require(compiledFailingShapes())
    let (machine, node) = try #require(startedMachine(compiled))
    defer { machine.releaseAllValues() }
    let broken = try #require(customShapeActions(in: node).first)
    #expect(machine.beginAction(try #require(firstShapeButton(in: node)), allowingSteps: 1_000_000))
    #expect(machine.run(stepQuantum: 50) == .paused)
    let paused = machine.heapStatistics.liveBytes
    guard case .failed(let trap) = machine.shapePath(action: broken, in: rect) else {
        Issue.record("the shape drew")
        return
    }
    #expect(trap?.reason == .indexOutOfRange)
    #expect(machine.heapStatistics.liveBytes == paused)
}

private let pausedActionWithAShape = """
import SwiftUI

struct Plain: Shape {
    func path(in rect: CGRect) -> Path {
        Path(rect)
    }
}

struct ContentView: View {
    @State private var count = 0

    var body: some View {
        VStack {
            Button("Count") {
                let held = Array(repeating: 1.5, count: 50_000)
                var total = 0.0
                for step in 0..<400 {
                    total += held[step]
                }
                count += 1
                print("finished", count, total)
            }
            Plain().fill(.red)
        }
    }
}
"""

private let pausedWriteBeforeAShape = """
import SwiftUI

struct Plain: Shape {
    func path(in rect: CGRect) -> Path {
        Path(rect)
    }
}

struct ContentView: View {
    @State private var count = 0

    var body: some View {
        VStack {
            Button("Count") {
                var total = 0
                for step in 0..<400 {
                    total += step
                }
                count += total
            }
            Plain().fill(.red)
        }
    }
}
"""

@Test(arguments: [1, 3])
func aShapeDrawnWhileAnActionIsPausedLeavesItsWritesNoted(stepQuantum: Int) throws {
    guard case .compiled(let compiled) = compileProgram(source: pausedWriteBeforeAShape) else {
        Issue.record("the program did not compile")
        return
    }
    let (machine, node) = try #require(startedMachine(compiled))
    defer { machine.releaseAllValues() }
    let shape = try #require(customShapeActions(in: node).first)
    machine.beginWriteTracking()
    #expect(machine.beginAction(try #require(firstShapeButton(in: node)), allowingSteps: 1_000_000))
    #expect(machine.run(stepQuantum: stepQuantum) == .paused)
    guard case .drawn = machine.shapePath(action: shape, in: rect) else {
        Issue.record("the shape did not draw")
        return
    }
    var status = machine.run(stepQuantum: stepQuantum)
    while status == .paused { status = machine.run(stepQuantum: stepQuantum) }
    #expect(status == .completed)
    #expect(machine.finishWriteTracking() == [.plain])
}

@Test func aShapeDrawnNearTheMemoryLimitNeverCutsAPausedActionShort() throws {
    guard case .compiled(let compiled) = compileProgram(source: pausedActionWithAShape) else {
        Issue.record("the program did not compile")
        return
    }
    func pausedMachine(limit: Int) -> (Machine, Int)? {
        guard let (machine, node) = startedMachine(compiled, limits: ResourceLimits(maximumHeapBytes: limit)),
              let shape = customShapeActions(in: node).first,
              let action = firstShapeButton(in: node),
              machine.beginAction(action, allowingSteps: 1_000_000),
              machine.run(stepQuantum: 50) == .paused else { return nil }
        return (machine, shape)
    }
    let (measuring, _) = try #require(pausedMachine(limit: 1 << 30))
    var low = measuring.heapStatistics.liveBytes
    measuring.releaseAllValues()
    var high = low + (1 << 22)
    while low < high {
        let middle = (low + high) / 2
        if let (machine, _) = pausedMachine(limit: middle) {
            machine.releaseAllValues()
            high = middle
        } else {
            low = middle + 1
        }
    }
    var checked = 0
    for margin in stride(from: 0, through: 4096, by: 8) {
        guard let (machine, shape) = pausedMachine(limit: low + margin) else { continue }
        defer { machine.releaseAllValues() }
        checked += 1
        switch machine.shapePath(action: shape, in: rect) {
        case .drawn:
            var status = machine.run(stepQuantum: 50)
            while status == .paused { status = machine.run(stepQuantum: 50) }
            if case .trapped(let trap) = status {
                #expect(trap.reason == .memoryLimitExceeded, "margin \(margin): \(trap.reason)")
            } else {
                #expect(machine.takeOutput() == "finished 1 600.0\n", "margin \(margin): the paused action was cut short")
            }
        case .failed(let trap):
            #expect(trap?.reason == .memoryLimitExceeded, "margin \(margin): the shape failed with \(String(describing: trap))")
        }
    }
    #expect(checked > 0)
}
