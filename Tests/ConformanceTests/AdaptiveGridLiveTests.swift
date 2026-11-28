import Engine
import EngineBytecode
import EngineHarness
import EngineSwiftUI
import Foundation
import Testing
import ViewSnapshot

private func adaptiveGridProgram(_ grid: String) -> String {
    """
    import SwiftUI

    struct ContentView: View {
        var body: some View {
            \(grid)
                .frame(width: 300, height: 200)
                .clipped()
        }
    }
    """
}

let oversizedAdaptiveGrids = [
    "LazyVGrid(columns: [GridItem(.adaptive(minimum: 1), spacing: 0)]) { ForEach(0..<12) { index in Text(\"\\(index)\") } }.frame(width: 1e9)",
    "LazyHGrid(rows: [GridItem(.adaptive(minimum: 1), spacing: 0)]) { ForEach(0..<12) { index in Text(\"\\(index)\") } }.frame(height: 1e9)",
    "LazyVGrid(columns: [GridItem(.fixed(20)), GridItem(.adaptive(minimum: 2))]) { Text(\"a\") }.frame(width: 1e8)",
]

@MainActor
func checkOversizedAdaptiveGridStops(_ grid: String) async throws {
    let start = ContinuousClock.now
    guard case .compiled(let compiled) = compileProgram(source: adaptiveGridProgram(grid)), let live = LiveProgram(compiled) else {
        Issue.record("engine did not produce a view")
        return
    }
    let deadline = ContinuousClock.now + .seconds(5)
    while live.model.failure == nil, ContinuousClock.now < deadline {
        try await Task.sleep(for: .milliseconds(10))
    }
    #expect(live.model.failure?.reason == .adaptiveGridTooLarge, "\(String(describing: live.model.failure))")
    #expect(start.duration(to: .now) < .seconds(3), "the grid took \(start.duration(to: .now)) to stop")
    _ = await live.finish()
}

@MainActor
func checkAdaptiveGridWithinTheLimitKeepsRunning() async throws {
    let grid = "LazyVGrid(columns: [GridItem(.adaptive(minimum: 1), spacing: 0)]) { ForEach(0..<12) { index in Text(\"\\(index)\") } }.frame(width: \(maximumAdaptiveGridTracks))"
    guard case .compiled(let compiled) = compileProgram(source: adaptiveGridProgram(grid)), let live = LiveProgram(compiled) else {
        Issue.record("engine did not produce a view")
        return
    }
    #expect(await live.waitUntilIdle())
    try await Task.sleep(for: .milliseconds(200))
    #expect(live.model.failure == nil, "\(String(describing: live.model.failure))")
    _ = await live.finish()
}

@MainActor
@Test("A snapshot of an adaptive grid given room for more tracks than the limit reports the stop, as the live program does", arguments: oversizedAdaptiveGrids)
func anOversizedAdaptiveGridSnapshotStops(grid: String) throws {
    guard case .compiled(let compiled) = compileProgram(source: adaptiveGridProgram(grid)) else {
        Issue.record("engine rejected the program")
        return
    }
    let session = ProgramSession(compiled)
    defer { _ = session.close() }
    let settled = drawSettled(session) { node, report, stop in
        snapshotPNG(of: InterpretedView(node: node, reportGeometry: report, recordLayoutStop: stop))
    }
    #expect(settled?.layoutStop == .adaptiveGridTooLarge)
}
