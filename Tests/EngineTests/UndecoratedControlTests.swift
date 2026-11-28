import AppKit
import Engine
import EngineHarness
import EngineSwiftUI
import EngineVM
import Foundation
import SwiftUI
import Testing
import ViewSnapshot

private let undecoratedControlsProgram = """
import SwiftUI

struct ContentView: View {
    @State private var text = ""
    @State private var isOn = false
    @State private var count = 0

    var body: some View {
        VStack {
            TextField("Name", text: $text)
                .frame(width: 160)
                .onChange(of: text) { _, newValue in print("text", newValue) }
            Toggle("On", isOn: $isOn)
                .onChange(of: isOn) { _, newValue in print("on", newValue) }
            Button("Press") {
                count += 1
                print("count", count)
            }
            .padding(2)
            Text("\\(count) \\(text) \\(isOn)")
                .font(.headline)
        }
        .padding()
    }
}
"""

private let undecoratedSteps: [InteractionStep] = [.type(0, text: "ab"), .toggle(1, to: true), .press(0)]

@MainActor
private func waitUntilSettled(_ model: ProgramModel) async throws {
    let deadline = ContinuousClock.now + .seconds(10)
    while !model.isSettled, ContinuousClock.now < deadline {
        try await Task.sleep(for: .milliseconds(5))
    }
}

@MainActor
private func decoratedOutput(_ compiled: CompiledProgram) async throws -> String {
    let live = try #require(LiveProgram(compiled, showsNavigationBars: false))
    #expect(await live.waitUntilIdle(limit: .seconds(10)))
    for step in undecoratedSteps {
        #expect(live.perform(step), "decorated step \(step) found no control")
        #expect(await live.waitUntilIdle(limit: .seconds(10)))
    }
    live.closeWindow()
    return live.session.takeOutput()
}

@MainActor
private func frameFromTheViews(for step: InteractionStep, in live: LiveSnapshot) -> CGRect? {
    switch step {
    case .type: live.textFieldFrames().first
    case .toggle: live.focusRingFrames().first
    default: live.focusRingFrames().dropFirst().first
    }
}

extension OneAtATimeOnTheMainActor {
@MainActor
@Suite(.serialized)
struct UndecoratedControlTests {
    @Test("Controls drawn typed, with no decorator, take real clicks and keys, keep focus and print what the decorated run prints")
    func undecoratedControlsTakeRealEvents() async throws {
        guard case .compiled(let compiled) = compileProgram(source: undecoratedControlsProgram) else {
            Issue.record("the program was rejected")
            return
        }
        let expected = try await decoratedOutput(compiled)
        let session = ProgramSession(compiled)
        guard case .rendered(let first) = session.outcome else {
            Issue.record("no view")
            return
        }
        let model = ProgramModel(
            node: first,
            handle: { events in
                if case .rendered(let view) = await session.handle(events) { return view }
                return nil
            },
            publication: { session.takePublication() }
        )
        var located: ((InteractionStep) -> CGRect?)?
        let live = LiveSnapshot(ProgramView(model: model, showsNavigationBars: false, bridgeShape: .typed)) { step, _ in located?(step) }
        located = { step in frameFromTheViews(for: step, in: live) }
        #expect(live.textFieldFrames().count == 1)
        #expect(live.focusRingFrames().count == 2)
        #expect(live.begin(undecoratedSteps[0]) != nil, "the field was not found or took no focus")
        try await waitUntilSettled(model)
        #expect(live.isEditingText, "the field lost focus while typing")
        for step in undecoratedSteps.dropFirst() {
            #expect(live.perform(step), "step \(step) found no control")
            try await waitUntilSettled(model)
        }
        live.finish()
        try await waitUntilSettled(model)
        let output = session.takeOutput()
        #expect(output.contains("text ab"), "\(output)")
        #expect(output == expected, "undecorated printed \(output.debugDescription), decorated printed \(expected.debugDescription)")
        #if DEBUG
        #expect(model.slotRootTypeChanges.isEmpty, "\(model.slotRootTypeChanges)")
        #endif
        _ = session.close()
    }
}
}
