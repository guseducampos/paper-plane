import Engine
import EngineBytecode
import Testing

@Test("A chart scale domain whose lower bound is above its upper bound traps as Swift's range does")
func aReversedChartScaleDomainTraps() throws {
    let source = """
    import Charts
    import SwiftUI

    struct ContentView: View {
        let lower = 10

        var body: some View {
            Chart {
                PointMark(x: .value("X", 1), y: .value("Y", 2))
            }
            .chartXScale(domain: lower...5)
        }
    }
    """
    guard case .compiled(let compiled) = compileProgram(source: source) else {
        Issue.record("engine rejected the program")
        return
    }
    let session = ProgramSession(compiled)
    defer { _ = session.close() }
    guard case .trapped(let trap) = session.outcome else {
        Issue.record("expected a trap, got \(session.outcome)")
        return
    }
    #expect(trap.cause == .invalidRange)
}
