import Engine
import EngineBytecode
@testable import EngineSwiftUI
import EngineVM
import Foundation
import Testing

private func readerProgram(_ body: String) -> String {
    """
    import SwiftUI

    struct ContentView: View {
        var body: some View {
            \(body)
        }
    }
    """
}

private func outcome(of body: String) -> ViewOutcome? {
    guard case .compiled(let compiled) = compileProgram(source: readerProgram(body)) else { return nil }
    let session = ProgramSession(compiled)
    defer { _ = session.close() }
    return session.outcome
}

private func measuredOutcome(of body: String) -> ViewOutcome? {
    guard case .compiled(let compiled) = compileProgram(source: readerProgram(body)) else { return nil }
    let session = ProgramSession(compiled)
    defer { _ = session.close() }
    while case .rendered(let node) = session.outcome {
        let unmeasured = geometryReaders(in: node).compactMap { $0.boolBinding(2) }.filter { !$0.value }
        guard !unmeasured.isEmpty else { break }
        for flag in unmeasured {
            _ = session.write(binding: flag.id, .bool(true))
        }
    }
    return session.outcome
}

private func geometryReaders(in node: ViewNode) -> [ViewNode] {
    var found = node.api == geometryReaderViewAPI ? [node] : []
    for argument in node.arguments {
        switch argument {
        case .view(let child)?: found += geometryReaders(in: child)
        case .views(let children)?: found += children.flatMap(geometryReaders(in:))
        default: break
        }
    }
    return found
}

private func trapReason(_ outcome: ViewOutcome?) -> TrapReason? {
    if case .trapped(let trap)? = outcome { return trap.cause }
    return nil
}

@Test func aScreenHoldsAtMostTheLimitOfGeometryReaders() {
    let within = "VStack { ForEach(0..<\(maximumGeometryReaders)) { _ in GeometryReader { proxy in Text(\"\\(proxy.size.width)\") } } }"
    if case .rendered? = outcome(of: within) {} else {
        Issue.record("\(maximumGeometryReaders) readers did not render")
    }
    let beyond = "VStack { ForEach(0..<\(maximumGeometryReaders + 1)) { _ in GeometryReader { proxy in Text(\"\\(proxy.size.width)\") } } }"
    #expect(trapReason(outcome(of: beyond)) == .tooManyGeometryReaders)
}

@Test func nestedGeometryReadersCountTowardTheContainerDepth() {
    let nested = { (depth: Int) in
        String(repeating: "GeometryReader { _ in ", count: depth) + "Text(\"deep\")" + String(repeating: " }", count: depth)
    }
    if case .rendered? = measuredOutcome(of: nested(maximumCostlyContainerNesting)) {} else {
        Issue.record("readers nested \(maximumCostlyContainerNesting) deep did not render")
    }
    #expect(trapReason(measuredOutcome(of: nested(maximumCostlyContainerNesting + 1))) == .containersNestedTooDeeply)
}

@Test(arguments: [
    (CGFloat.nan, 0.0), (-CGFloat.infinity, 0.0), (CGFloat.infinity, 0.0), (-4, 0.0), (0, 0.0), (12.5, 12.5), (2e12, 1e9),
])
func reportedSizesAreSanitizedBeforeTheProgramSeesThem(_ reported: CGFloat, _ expected: Double) {
    #expect(sanitizedGeometryDimension(reported) == expected)
}

@MainActor
private func readerModel() -> (model: ProgramModel, width: Int, session: ProgramSession)? {
    guard case .compiled(let compiled) = compileProgram(source: readerProgram("GeometryReader { proxy in Text(\"\\(proxy.size.width)\") }")) else {
        return nil
    }
    let session = ProgramSession(compiled)
    guard case .rendered(let node) = session.outcome, let width = findGeometryReader(in: node)?.doubleBinding(0) else {
        _ = session.close()
        return nil
    }
    let model = ProgramModel(
        node: node,
        handle: { events in
            if case .rendered(let view) = await session.handle(events) { return view }
            return nil
        },
        failure: { session.failure }
    )
    return (model, width.id, session)
}

@MainActor
private func report(_ values: [Double], to model: ProgramModel, binding: Int) async throws -> Int {
    var reports = 0
    for value in values where model.failure == nil {
        reports += 1
        model.reportGeometry(binding, .double(value))
        while model.hasPendingGeometry {
            try await Task.sleep(for: .milliseconds(1))
        }
    }
    return reports
}

@MainActor
@Test("Size reports that keep returning to the sizes they just had stop the program with a typed failure")
func sizeReportsThatNeverSettleStopTheProgram() async throws {
    let reader = try #require(readerModel())
    defer { _ = reader.session.close() }
    let alternating = (0..<(maximumRepeatedGeometryReports * 2)).map { Double($0 % 2 == 0 ? 100 : 200) }
    let reports = try await report(alternating, to: reader.model, binding: reader.width)
    #expect(reader.model.failure?.reason == .geometryDidNotSettle, "\(String(describing: reader.model.failure)) after \(reports) reports")
    #expect(reports == maximumRepeatedGeometryReports + 2)
}

@MainActor
@Test("Size reports from a repeating animation at 120 frames a second never stop the program")
func animatedSizeReportsKeepRunning() async throws {
    let reader = try #require(readerModel())
    defer { _ = reader.session.close() }
    let frames = 120 * 4
    let triangle = (0..<frames).map { frame -> Double in
        let phase = Double(frame % 240) / 120
        return 100 + 200 * (phase <= 1 ? phase : 2 - phase)
    }
    let reports = try await report(triangle, to: reader.model, binding: reader.width)
    #expect(reader.model.failure == nil, "\(String(describing: reader.model.failure)) after \(reports) reports")
    #expect(reports == frames)
}

private func findGeometryReader(in node: ViewNode) -> ViewNode? {
    if node.api == geometryReaderViewAPI { return node }
    for argument in node.arguments {
        switch argument {
        case .view(let child)?: if let found = findGeometryReader(in: child) { return found }
        case .views(let children)?:
            for child in children {
                if let found = findGeometryReader(in: child) { return found }
            }
        default: break
        }
    }
    return nil
}
