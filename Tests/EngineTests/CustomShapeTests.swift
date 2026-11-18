@testable import Engine
import EngineBytecode
import EngineVM
import Testing

private let shapes = """
import SwiftUI

struct Bar: Shape {
    var height: Double

    func path(in rect: CGRect) -> Path {
        Path(CGRect(x: rect.minX, y: rect.maxY - height, width: rect.width, height: height))
    }
}

struct Endless: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        var x = 0.0
        while x >= 0 {
            x += 1
            if x > 1e6 { x = 0 }
        }
        path.addRect(rect)
        return path
    }
}

struct ContentView: View {
    @State private var count = 0

    var body: some View {
        VStack {
            Button("Grow") {
                for step in 0..<2000 {
                    count += step % 2
                }
            }
            Bar(height: Double(count)).fill(.red)
            Endless().fill(.blue)
        }
    }
}
"""

private func shapeActions(in node: ViewNode) -> [Int] {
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

private func fingerprint(of action: Int, in node: ViewNode) -> Int? {
    var found: Int?
    func visit(_ node: ViewNode) {
        if node.api == customShapeViewAPI, node.action(0) == action { found = node.int(1) }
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

private func firstButtonAction(in node: ViewNode) -> Int? {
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

private let unit = ShapeRect(x: 0, y: 0, width: 10, height: 20)

@Test func aShapeIsDrawnOncePerValueAndRectAndAgainWhenItsValueChanges() throws {
    guard case .compiled(let compiled) = compileProgram(source: shapes) else {
        Issue.record("the program did not compile")
        return
    }
    let session = ProgramSession(compiled)
    defer { _ = session.close() }
    guard case .rendered(let node) = session.outcome else {
        Issue.record("no view")
        return
    }
    let bar = try #require(shapeActions(in: node).first)
    let first = try #require(fingerprint(of: bar, in: node))
    #expect(session.shapePath(action: bar, fingerprint: first, in: unit) == [9, 0, 20, 10, 0])
    _ = session.shapePath(action: bar, fingerprint: first, in: unit)
    #expect(session.shapePathEvaluations == 1)
    _ = session.shapePath(action: bar, fingerprint: first, in: ShapeRect(x: 0, y: 0, width: 4, height: 20))
    #expect(session.shapePathEvaluations == 2)
    guard case .rendered(let grown) = session.perform(action: try #require(firstButtonAction(in: node))) else {
        Issue.record("the press did not render")
        return
    }
    let changed = try #require(fingerprint(of: bar, in: grown))
    #expect(changed != first)
    #expect(session.shapePath(action: bar, fingerprint: changed, in: unit) == [9, 0, -980, 10, 1000])
    #expect(session.shapeFailure == nil)
}

@Test func aShapeThatRunsTooLongDrawsNothingAndStopsTheProgram() throws {
    guard case .compiled(let compiled) = compileProgram(source: shapes) else {
        Issue.record("the program did not compile")
        return
    }
    let session = ProgramSession(compiled)
    defer { _ = session.close() }
    guard case .rendered(let node) = session.outcome else {
        Issue.record("no view")
        return
    }
    let endless = try #require(shapeActions(in: node).last)
    let start = ContinuousClock.now
    #expect(session.shapePath(action: endless, fingerprint: fingerprint(of: endless, in: node) ?? 0, in: unit).isEmpty)
    #expect(start.duration(to: .now) < .seconds(2))
    #expect(session.shapeFailure?.cause == .stepLimitExceeded)
    #expect(session.failure?.reason == .stepLimitExceeded)
    guard case .trapped = session.perform(action: try #require(firstButtonAction(in: node))) else {
        Issue.record("the program kept running after the shape failed")
        return
    }
}

@Test func aShapeDrawnWhileAnActionIsPausedLeavesTheActionToFinishAsBefore() throws {
    guard case .compiled(let compiled) = compileProgram(source: shapes) else {
        Issue.record("the program did not compile")
        return
    }
    let machine = Machine(program: compiled.program)
    defer { machine.releaseAllValues() }
    guard case .completed = machine.run(), let root = machine.rootViewFunction else {
        Issue.record("the program did not start")
        return
    }
    if let setup = machine.rootSetupFunction {
        machine.beginCall(function: setup)
        _ = machine.run()
    }
    machine.beginCall(function: root)
    _ = machine.run()
    let node = try #require(machine.takeViewResult())
    let bar = try #require(shapeActions(in: node).first)
    #expect(machine.beginAction(try #require(firstButtonAction(in: node)), allowingSteps: 1_000_000))
    #expect(machine.run(stepQuantum: 50) == .paused)
    #expect(machine.shapePath(action: bar, in: unit) == .drawn([9, 0, 20, 10, 0]))
    while case .paused = machine.run(stepQuantum: 50) {}
    machine.beginCall(function: root)
    _ = machine.run()
    let grown = try #require(machine.takeViewResult())
    let after = try #require(shapeActions(in: grown).first)
    #expect(machine.shapePath(action: after, in: unit) == .drawn([9, 0, -980, 10, 1000]))
}

@Test(arguments: ["struct Tick: View, Shape {\n    var body: some View { Text(\"a\") }\n", "enum Tick: Shape {\n    case small\n"])
func aShapeConformanceOutsideAPlainStructNamesShape(_ opening: String) {
    let source = "import SwiftUI\n\n\(opening)    func path(in rect: CGRect) -> Path { Path(rect) }\n}\n\nstruct ContentView: View {\n    var body: some View { Text(\"a\") }\n}\n"
    guard case .rejected(let diagnostics) = compileProgram(source: source) else {
        Issue.record("the program compiled")
        return
    }
    #expect(diagnostics.contains { $0.item.hasPrefix("conformance to Shape here") })
    #expect(!diagnostics.contains { $0.item.contains("InsettableShape") })
}

@Test func aShapeClosureIsNeverRunAsAnActionOrATaskAndAnActionNeverAsAShape() throws {
    guard case .compiled(let compiled) = compileProgram(source: shapes) else {
        Issue.record("the program did not compile")
        return
    }
    let session = ProgramSession(compiled)
    defer { _ = session.close() }
    guard case .rendered(let node) = session.outcome else {
        Issue.record("no view")
        return
    }
    let bar = try #require(shapeActions(in: node).first)
    let button = try #require(firstButtonAction(in: node))
    guard case .rendered(let after) = session.perform(action: bar) else {
        Issue.record("performing a shape's id stopped the program")
        return
    }
    #expect(after == node)
    #expect(session.takeOutput().isEmpty)
    #expect(session.shapePath(action: button, fingerprint: 0, in: unit).isEmpty)
    #expect(session.failure == nil)
    let machine = Machine(program: compiled.program)
    defer { machine.releaseAllValues() }
    guard case .completed = machine.run(), let root = machine.rootViewFunction else {
        Issue.record("the program did not start")
        return
    }
    if let setup = machine.rootSetupFunction {
        machine.beginCall(function: setup)
        _ = machine.run()
    }
    machine.beginCall(function: root)
    _ = machine.run()
    let tree = try #require(machine.takeViewResult())
    #expect(machine.makeTask(fromAction: try #require(shapeActions(in: tree).first)) == nil)
    #expect(!machine.beginAction(try #require(shapeActions(in: tree).first), allowingSteps: 1000))
}
