import Engine
import EngineHarness
import EngineSwiftUI
import EngineVM
import SwiftUI
import Testing
import ViewSnapshot

private let pressedCounter = """
import SwiftUI

struct ContentView: View {
    @State private var count = 0

    var body: some View {
        Button("Count \\(count)") { count += 1 }
            .frame(width: 120, height: 30)
    }
}
"""

@MainActor
private func counterModel() -> (ProgramSession, ProgramModel, Int)? {
    guard case .compiled(let compiled) = compileProgram(source: pressedCounter) else { return nil }
    let session = ProgramSession(compiled)
    guard case .rendered(let first) = session.outcome, let action = EngineControls.actionID(at: 0, in: first) else {
        _ = session.close()
        return nil
    }
    let model = ProgramModel(
        node: first,
        handle: { events in
            if case .rendered(let view) = await session.handle(events) { return view }
            return nil
        },
        transaction: { session.takeTransaction() },
        intermediateSteps: { session.takeIntermediateSteps() }
    )
    return (session, model, action)
}

@MainActor
@Test("A ProgramView and its model are released once the view is gone")
func aProgramViewAndItsModelAreReleased() async throws {
    weak var weakModel: ProgramModel?
    var session: ProgramSession?
    do {
        let (running, model, _) = try #require(counterModel())
        session = running
        weakModel = model
        _ = snapshotPNG(of: ProgramView(model: model))
    }
    try await Task.sleep(for: .milliseconds(50))
    #expect(weakModel == nil, "the model outlived its view")
    _ = session?.close()
}

extension LiveWindowTests {
    @MainActor
    @Test("Two ProgramViews of one model both draw its current tree")
    func twoProgramViewsOfOneModelDrawTheCurrentTree() async throws {
        let (session, model, action) = try #require(counterModel())
        let shown = LiveSnapshot(HStack(spacing: 0) { ProgramView(model: model); ProgramView(model: model) })
        _ = shown.image()
        model.perform(action)
        try await waitForIdle(model)
        let pressed = shown.image()
        shown.finish()
        let fresh = LiveSnapshot(HStack(spacing: 0) { ProgramView(model: model); ProgramView(model: model) })
        let expected = fresh.image()
        fresh.finish()
        #expect(pressed != nil && pressed == expected, "a view of the model kept an old tree")
        #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
    }
}
