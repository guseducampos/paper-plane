import Engine
import EngineHarness
import EngineSwiftUI
import EngineVM
import Foundation
import Testing

private let tickerProgram = """
import SwiftUI

struct Ticker: View {
    @State private var ticks = 0

    var body: some View {
        Text("Ticks \\(ticks)")
            .task {
                print("started")
                while !Task.isCancelled {
                    try? await Task.sleep(for: .milliseconds(20))
                    ticks += 1
                }
                print("stopped")
            }
    }
}

struct ContentView: View {
    @State private var showsTicker = true

    var body: some View {
        VStack {
            Button("Hide") { showsTicker = false }
            if showsTicker {
                Ticker()
            }
        }
        .padding()
    }
}
"""

private func tickCount(in root: ViewNode) -> Int? {
    var found: Int?
    func visit(_ node: ViewNode) {
        if node.api == -1, case .string(let prefix)? = node.arguments.first, prefix == "Ticks ", case .int(let value)? = node.arguments.dropFirst().first {
            found = value
        }
        for argument in node.arguments {
            switch argument {
            case .view(let child)?: visit(child)
            case .views(let children)?: children.forEach(visit)
            default: continue
            }
        }
    }
    visit(root)
    return found
}

@MainActor
func checkTaskModifierFollowsItsView() async throws {
    guard case .compiled(let compiled) = compileProgram(source: tickerProgram) else {
        Issue.record("program was rejected")
        return
    }
    let live = try #require(LiveProgram(compiled, showsNavigationBars: false))
    let deadline = ContinuousClock.now + .seconds(10)
    while (live.model.node.flatMap(tickCount) ?? 0) < 3, ContinuousClock.now < deadline {
        try await Task.sleep(for: .milliseconds(10))
    }
    #expect((live.model.node.flatMap(tickCount) ?? 0) >= 3)
    #expect(live.session.liveTaskCount == 1)
    #expect(live.perform(.press(0)))
    while live.session.liveTaskCount > 0 || live.model.hasLiveTasks, ContinuousClock.now < deadline {
        try await Task.sleep(for: .milliseconds(10))
    }
    #expect(live.session.liveTaskCount == 0)
    #expect(!live.model.hasLiveTasks)
    #expect(live.model.node.flatMap(tickCount) == nil)
    #expect(live.session.takeOutput() == "started\nstopped\n")
    #expect(live.finish() == LeakReport(liveObjects: 0, liveBytes: 0))
}
