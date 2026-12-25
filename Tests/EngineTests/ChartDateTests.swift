import Engine
import EngineBytecode
import Testing

private func chartSource(plotting date: String, domain: String = "") -> String {
    """
    import Charts
    import SwiftUI

    struct ContentView: View {
        let start = Date(timeIntervalSince1970: 0)

        var body: some View {
            Chart {
                PointMark(x: .value("Day", \(date)), y: .value("Value", 2))
            }
            \(domain)
        }
    }
    """
}

private func trapCause(_ source: String) -> TrapReason? {
    guard case .compiled(let compiled) = compileProgram(source: source) else {
        Issue.record("engine rejected the program")
        return nil
    }
    let session = ProgramSession(compiled)
    defer { _ = session.close() }
    guard case .trapped(let trap) = session.outcome else { return nil }
    return trap.cause
}

@Test("A chart date domain whose lower bound is above its upper bound traps as Swift's range does")
func aReversedChartDateDomainTraps() {
    #expect(trapCause(chartSource(plotting: "start", domain: ".chartXScale(domain: start.addingTimeInterval(10)...start)")) == .invalidRange)
}

@Test("A chart date domain of two dates before 2001 compares them as dates, not as their bits")
func aDateDomainBeforeTheReferenceDateDoesNotTrap() {
    #expect(trapCause(chartSource(plotting: "start", domain: ".chartXScale(domain: start...start.addingTimeInterval(86_400 * 3_650))")) == nil)
    #expect(trapCause(chartSource(plotting: "start", domain: ".chartYScale(domain: start.addingTimeInterval(-86_400)...start)")) == nil)
}

@Test("A plotted date beyond the date limit stops the program before it reaches Charts", arguments: [
    "Date(timeIntervalSince1970: 1e13)", "Date(timeIntervalSince1970: -1e13)", "Date(timeIntervalSinceReferenceDate: 1e18)",
    "start.addingTimeInterval(Double.infinity)", "start.addingTimeInterval(-Double.infinity)", "start.addingTimeInterval(Double.nan)",
])
func aPlottedDateBeyondTheLimitTraps(date: String) {
    #expect(trapCause(chartSource(plotting: date)) == .invalidViewArgument)
    let domainTrap = trapCause(chartSource(plotting: "start", domain: ".chartXScale(domain: \(date)...\(date))"))
    #expect(domainTrap == (date.contains("nan") ? .invalidRange : .invalidViewArgument))
}

@Test("A listed axis value beyond the number or date limit stops the program before it reaches Charts", arguments: [
    "[0, start.timeIntervalSince1970 / 0]", "[0, 1 / start.timeIntervalSince1970]", "[start.timeIntervalSince1970 + 2e9]",
    "[Int(start.timeIntervalSince1970) - 2_000_000_000, 0]", "[start, Date(timeIntervalSince1970: 1e13)]",
])
func aListedAxisValueBeyondTheLimitTraps(values: String) {
    for axis in ["chartXAxis", "chartYAxis"] {
        #expect(trapCause(chartSource(plotting: "start", domain: ".\(axis) { AxisMarks(values: \(values)) }")) == .invalidViewArgument)
        #expect(trapCause(chartSource(plotting: "start", domain: ".\(axis) { AxisMarks(values: [start]) }")) == nil)
    }
}

@Test("Plotted dates at the ends of the date limit draw", arguments: [
    "Date(timeIntervalSinceReferenceDate: 1e12)", "Date(timeIntervalSinceReferenceDate: -1e12)", "Date.distantPast", "Date.distantFuture",
])
func plottedDatesAtTheLimitRun(date: String) {
    #expect(trapCause(chartSource(plotting: date)) == nil)
    #expect(trapCause(chartSource(plotting: "start", domain: ".chartXScale(domain: \(date)...\(date))")) == nil)
}
