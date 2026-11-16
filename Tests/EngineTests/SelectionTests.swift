import Engine
import EngineBytecode
import EngineVM
import Testing

private func selectionSession(_ body: String) -> ProgramSession? {
    guard case .compiled(let compiled) = compileProgram(source: "import SwiftUI\n\n" + body) else { return nil }
    return ProgramSession(compiled)
}

private func rendered(_ outcome: ViewOutcome) -> ViewNode? {
    if case .rendered(let node) = outcome { return node }
    return nil
}

private let nestedPickers = """
struct Nest: View {
    let depth: Int
    @State private var choice = 0

    var body: some View {
        Picker("p", selection: $choice) {
            Text("a").tag(0)
            if depth > 0 {
                Nest(depth: depth - 1)
            }
        }
        .pickerStyle(.inline)
    }
}

struct ContentView: View {
    var body: some View { Nest(depth: DEPTH) }
}
"""

@Test func pickersNestedThroughChildViewsStopAtTheLimit() throws {
    let atLimit = try #require(selectionSession(nestedPickers.replacingOccurrences(of: "DEPTH", with: "\(maximumCostlyContainerNesting - 1)")))
    #expect(rendered(atLimit.outcome) != nil)
    #expect(atLimit.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    let pastLimit = try #require(selectionSession(nestedPickers.replacingOccurrences(of: "DEPTH", with: "\(maximumCostlyContainerNesting)")))
    guard case .trapped(let trap) = pastLimit.outcome else {
        Issue.record("expected the nesting limit to trap")
        return
    }
    #expect(trap.reason == TrapReason.containersNestedTooDeeply.message)
    #expect(pastLimit.close() == LeakReport(liveObjects: 0, liveBytes: 0))
}
