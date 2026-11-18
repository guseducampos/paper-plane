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
@Test("Size reports that never settle stop the program with a typed failure")
func sizeReportsThatNeverSettleStopTheProgram() async throws {
    guard case .compiled(let compiled) = compileProgram(source: readerProgram("GeometryReader { proxy in Text(\"\\(proxy.size.width)\") }")) else {
        Issue.record("the program did not compile")
        return
    }
    let session = ProgramSession(compiled)
    defer { _ = session.close() }
    guard case .rendered(let node) = session.outcome, let width = findGeometryReader(in: node)?.doubleBinding(0) else {
        Issue.record("no reader in the tree")
        return
    }
    let model = ProgramModel(
        node: node,
        handle: { events in
            if case .rendered(let view) = await session.handle(events) { return view }
            return nil
        },
        failure: { session.failure }
    )
    let instant = ContinuousClock.now
    model.geometryClock = { instant }
    var reports = 0
    while model.failure == nil, reports <= maximumGeometryUpdatesPerSecond * 2 {
        reports += 1
        model.reportGeometry(width.id, .double(reports % 2 == 0 ? 100 : 200))
        while model.hasPendingGeometry {
            try await Task.sleep(for: .milliseconds(1))
        }
    }
    #expect(model.failure?.reason == .geometryDidNotSettle, "\(String(describing: model.failure)) after \(reports) reports")
    #expect(reports == maximumGeometryUpdatesPerSecond + 1)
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
