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
        publication: { session.takePublication() }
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

private let slowAnimatedAction = """
import SwiftUI

struct ContentView: View {
    @State private var a = 0
    @State private var b = 0

    var body: some View {
        Button("a \\(a) b \\(b)") {
            var spin = 0
            for step in 0..<300_000 { spin = (spin + step) % 1_000 }
            withAnimation(.linear(duration: 0.2)) { a += 1 }
            b += spin == -1 ? 0 : 1
        }
        .onChange(of: a) { old, new in print("a changed", old, new) }
    }
}
"""

extension LiveWindowTests {
    @MainActor
    @Test("A click queued behind a batch of several groups keeps that batch's change callbacks")
    func aQueuedClickKeepsTheChangeCallbacksOfEarlierGroups() async throws {
        guard case .compiled(let compiled) = compileProgram(source: slowAnimatedAction) else {
            Issue.record("the program was rejected")
            return
        }
        let live = try #require(LiveProgram(compiled, animates: true))
        let action = try #require(live.model.node.flatMap { EngineControls.actionID(at: 0, in: $0) })
        live.model.perform(action)
        live.model.perform(action)
        #expect(await live.waitUntilIdle(limit: .seconds(30)))
        try await Task.sleep(for: .milliseconds(300))
        #expect(await live.waitUntilIdle(limit: .seconds(30)))
        #expect(live.session.failure == nil, "\(String(describing: live.session.failure))")
        #expect(live.session.takeOutput() == "a changed 0 1\na changed 1 2\n")
        #expect(await live.finish() == LeakReport(liveObjects: 0, liveBytes: 0))
    }
}

@MainActor
@Test("Each ProgramModel gets a serial no other model shares, even after earlier models are freed")
func everyModelHasItsOwnSerial() throws {
    var serials: [Int] = []
    for _ in 0..<3 {
        let (running, model, _) = try #require(counterModel())
        serials.append(model.serial)
        _ = running.close()
    }
    #expect(Set(serials).count == 3)
    #expect(serials == serials.sorted())
}

private let fastAnimatedTimer = """
import SwiftUI

struct ContentView: View {
    @State private var a = 0
    @State private var b = 0
    @State private var seen = 0
    let timer = Timer.publish(every: 0.01, on: .main, in: .common).autoconnect()

    var body: some View {
        Text("a \\(a) b \\(b) seen \\(seen)")
            .onChange(of: a) { old, new in seen += 1 }
            .onReceive(timer) { _ in
                withAnimation(.linear(duration: 0.05)) { a += 1 }
                b += 1
            }
    }
}
"""

extension LiveWindowTests {
    @MainActor
    @Test("A fast timer whose ticks publish two groups never outlives its change callbacks")
    func aFastAnimatedTimerKeepsItsChangeCallbacks() async throws {
        guard case .compiled(let compiled) = compileProgram(source: fastAnimatedTimer) else {
            Issue.record("the program was rejected")
            return
        }
        let live = try #require(LiveProgram(compiled, animates: true))
        try await Task.sleep(for: .seconds(3))
        #expect(live.session.failure == nil, "\(String(describing: live.session.failure))")
        #expect(await live.finish() == LeakReport(liveObjects: 0, liveBytes: 0))
    }
}

private let fastTimerWithTransitions = """
import SwiftUI

struct ContentView: View {
    @State private var a = 0
    @State private var b = 0
    let timer = Timer.publish(every: 0.01, on: .main, in: .common).autoconnect()

    var body: some View {
        VStack {
            if a != b {
                Text("x").transition(.opacity).onDisappear { print("gone") }
            }
            Text("a \\(a) b \\(b)")
        }
        .onReceive(timer) { _ in
            withAnimation(.linear(duration: 0.3)) { a += 1 }
            b += 1
        }
    }
}
"""

extension LiveWindowTests {
    @MainActor
    @Test("A view shown only between two groups of a fast timer's ticks never stops the program when its onDisappear comes late")
    func lateDisappearancesOfViewsShownBetweenGroupsDoNotStop() async throws {
        guard case .compiled(let compiled) = compileProgram(source: fastTimerWithTransitions) else {
            Issue.record("the program was rejected")
            return
        }
        let live = try #require(LiveProgram(compiled, animates: true))
        try await Task.sleep(for: .seconds(3))
        #expect(live.session.failure == nil, "\(String(describing: live.session.failure))")
        #expect(await live.finish() == LeakReport(liveObjects: 0, liveBytes: 0))
    }
}

@MainActor
private final class ShownModel: ObservableObject {
    @Published var model: ProgramModel

    init(_ model: ProgramModel) {
        self.model = model
    }
}

private struct ModelSwitcher: View {
    @ObservedObject var shown: ShownModel

    var body: some View {
        ProgramView(model: shown.model)
    }
}

extension LiveWindowTests {
    @MainActor
    @Test("A ProgramView handed a new model draws that model's tree before it publishes")
    func aProgramViewHandedANewModelDrawsItsTree() async throws {
        let (firstSession, first, action) = try #require(counterModel())
        let (secondSession, second, _) = try #require(counterModel())
        let (thirdSession, third, _) = try #require(counterModel())
        let shown = ShownModel(first)
        let live = LiveSnapshot(ModelSwitcher(shown: shown))
        first.perform(action)
        try await waitForIdle(first)
        first.perform(action)
        try await waitForIdle(first)
        let pressed = live.image()
        shown.model = second
        _ = live.image()
        shown.model = third
        let swapped = live.image()
        live.finish()
        let fresh = LiveSnapshot(ProgramView(model: third))
        let expected = fresh.image()
        fresh.finish()
        #expect(pressed != expected, "the presses changed nothing")
        #expect(swapped != nil && swapped == expected, "the view kept the first model's tree")
        #expect(third.serial != first.serial)
        for session in [firstSession, secondSession, thirdSession] {
            #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
        }
    }
}
