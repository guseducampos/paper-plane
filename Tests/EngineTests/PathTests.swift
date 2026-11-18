import Engine
import EngineBytecode
import EngineVM
import Testing

private func pathOutcome(_ body: String, declarations: String = "") -> ViewOutcome? {
    let source = """
    import SwiftUI

    \(declarations)

    struct ContentView: View {
        var body: some View {
            \(body)
        }
    }
    """
    guard case .compiled(let compiled) = compileProgram(source: source) else { return nil }
    let session = ProgramSession(compiled)
    defer { _ = session.close() }
    return session.outcome
}

private func trapMessage(_ outcome: ViewOutcome?) -> String? {
    if case .trapped(let trap)? = outcome { return trap.reason }
    return nil
}

private func isRendered(_ outcome: ViewOutcome?) -> Bool {
    if case .rendered? = outcome { return true }
    return false
}

private let computed = "let big = Double(\"1e10\") ?? 0\nlet notANumber = Double(\"nan\") ?? 0\nlet infinite = Double(\"inf\") ?? 0\nlet edge = Double(\"1e9\") ?? 0"

@Test(arguments: [
    "Path { $0.move(to: CGPoint(x: big, y: 0)) }",
    "Path { $0.addLine(to: CGPoint(x: 0, y: notANumber)) }",
    "Path { $0.addLine(to: CGPoint(x: -infinite, y: 0)) }",
    "Path { $0.addArc(center: .zero, radius: big, startAngle: .degrees(0), endAngle: .degrees(90), clockwise: true) }",
    "Path { $0.addArc(center: .zero, radius: 4, startAngle: .degrees(notANumber), endAngle: .degrees(90), clockwise: true) }",
    "Path { $0.addArc(center: .zero, radius: 4, startAngle: .degrees(0), endAngle: .radians(-big), clockwise: true) }",
    "Path { $0.addCurve(to: .zero, control1: .zero, control2: CGPoint(x: infinite, y: 1)) }",
    "Path { $0.addQuadCurve(to: .zero, control: CGPoint(x: 1, y: -big)) }",
    "Path(CGRect(x: 0, y: 0, width: big, height: 1))",
    "Path(roundedRect: CGRect(x: 0, y: 0, width: 4, height: 4), cornerRadius: notANumber)",
    "Path(roundedRect: CGRect(x: 0, y: 0, width: 4, height: 4), cornerSize: CGSize(width: infinite, height: 1))",
    "Path(ellipseIn: CGRect(x: -big, y: 0, width: 4, height: 4))",
    "Path { $0.addRect(CGRect(x: 0, y: notANumber, width: 4, height: 4)) }",
    "Path { $0.addRoundedRect(in: .zero, cornerSize: CGSize(width: big, height: 1)) }",
    "Path { $0.addEllipse(in: CGRect(x: 0, y: 0, width: 4, height: infinite)) }",
    "Path { $0.addLines([.zero, CGPoint(x: big, y: 1)]) }",
])
func pathNumbersThatAreNotFiniteOrBeyondTheLimitTrap(_ body: String) {
    #expect(trapMessage(pathOutcome(body + ".stroke(.red)", declarations: computed)) == TrapReason.invalidPathNumber.message)
}

@Test func pathNumbersAtTheLimitDraw() {
    let body = "Path { $0.move(to: CGPoint(x: -edge, y: edge)); $0.addArc(center: .zero, radius: edge, startAngle: .degrees(edge), endAngle: .radians(-edge), clockwise: false) }.stroke(.red)"
    #expect(isRendered(pathOutcome(body, declarations: computed)))
}

@Test func zeroSizedAndNegativeRectsDraw() {
    let body = "Path { $0.addRect(CGRect(x: 10, y: 10, width: -40, height: -20)); $0.addEllipse(in: .zero); $0.addRoundedRect(in: CGRect(x: 0, y: 0, width: -5, height: 0), cornerSize: CGSize(width: -3, height: 100)) }.fill(.red)"
    #expect(isRendered(pathOutcome(body)))
}

@Test func aPathWithMoreNumbersThanTheLimitTraps() {
    let segments = maximumPathNumbers / 3 + 1
    let body = "Path { path in for index in 0..<\(segments) { path.addLine(to: CGPoint(x: index, y: 0)) } }.stroke(.red)"
    #expect(trapMessage(pathOutcome(body)) == TrapReason.pathTooLarge.message)
    let lines = "Path { $0.addLines(Array(repeating: CGPoint.zero, count: \(maximumPathNumbers / 2))) }.stroke(.red)"
    #expect(trapMessage(pathOutcome(lines)) == TrapReason.pathTooLarge.message)
}

@Test func pathsDrawnAtOnceStopAtTheProgramLimit() {
    let perPath = maximumPathNumbers / 3 - 1
    let count = maximumDrawnPathNumbers / (perPath * 3) + 1
    let body = "ForEach(0..<\(count)) { _ in Path { path in for index in 0..<\(perPath) { path.addLine(to: CGPoint(x: index, y: 0)) } }.stroke(.red) }"
    #expect(trapMessage(pathOutcome(body)) == TrapReason.pathTooLarge.message)
}

@Test(arguments: [
    ("Circle().trim(from: 0, to: big).fill(.red)", TrapReason.invalidViewArgument),
    ("Circle().trim(from: notANumber, to: 1).fill(.red)", TrapReason.invalidViewArgument),
    ("Circle().stroke(lineWidth: -big)", TrapReason.invalidViewArgument),
    ("Circle().stroke(style: StrokeStyle(lineWidth: infinite))", TrapReason.invalidViewArgument),
    ("Circle().stroke(style: StrokeStyle(miterLimit: big))", TrapReason.invalidViewArgument),
    ("Circle().stroke(.red, style: StrokeStyle(dashPhase: notANumber))", TrapReason.invalidViewArgument),
    ("Circle().stroke(style: StrokeStyle(dash: [2, big]))", TrapReason.invalidPathNumber),
    ("Circle().stroke(.red, style: StrokeStyle(dash: [notANumber]))", TrapReason.invalidPathNumber),
    ("Circle().stroke(style: StrokeStyle(dash: Array(repeating: 2, count: \(maximumDashCount + 1))))", TrapReason.pathTooLarge),
])
func strokeAndTrimNumbersBeyondTheLimitTrap(_ body: String, _ reason: TrapReason) {
    #expect(trapMessage(pathOutcome(body, declarations: computed)) == reason.message)
}

@Test func strokeAndTrimNumbersAtTheLimitDraw() {
    let body = "VStack { Circle().trim(from: -edge, to: edge).stroke(.red, style: StrokeStyle(lineWidth: edge, miterLimit: -edge, dash: Array(repeating: 0, count: \(maximumDashCount)), dashPhase: edge)); Circle().trim(from: 0.9, to: 0.1).stroke(lineWidth: -edge) }"
    #expect(isRendered(pathOutcome(body, declarations: computed)))
}
