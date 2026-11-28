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
    #expect(await live.finish() == LeakReport(liveObjects: 0, liveBytes: 0))
}

private let trappingProgram = """
import SwiftUI

struct ContentView: View {
    @State private var items = [1, 2]

    var body: some View {
        VStack {
            Text("Items \\(items.count)")
            Button("Break") {
                items.append(items[7])
            }
        }
        .padding()
        .frame(width: 260, height: 160)
    }
}
"""

@MainActor
func checkAStoppedProgramShowsItsFailure() async throws {
    guard case .compiled(let compiled) = compileProgram(source: trappingProgram) else {
        Issue.record("program was rejected")
        return
    }
    let live = try #require(LiveProgram(compiled, showsNavigationBars: false))
    _ = await live.waitUntilIdle()
    let before = live.image()
    #expect(live.model.failure == nil)
    #expect(live.perform(.press(0)))
    let deadline = ContinuousClock.now + .seconds(10)
    while live.model.failure == nil, ContinuousClock.now < deadline {
        try await Task.sleep(for: .milliseconds(10))
    }
    let failure = try #require(live.model.failure)
    #expect(failure == ProgramFailure(reason: .indexOutOfRange, line: 10, column: 30, message: TrapReason.indexOutOfRange.message))
    try await Task.sleep(for: .milliseconds(50))
    let after = live.image()
    #expect(before != nil && after != nil && before != after, "the failure notice was not drawn")
    #expect(!live.windowHasSheetOrChild)
    #expect(live.windowTitle.isEmpty)
    #expect(await live.finish() == LeakReport(liveObjects: 0, liveBytes: 0))
}

private let siblingTasksProgram = """
import SwiftUI

struct ContentView: View {
    @State private var values = [1]

    var body: some View {
        VStack {
            Text("First").task { _ = values[5] }
            Text("Second").task { try? await Task.sleep(for: .seconds(60)) }
            Text("Third").task { }
        }
    }
}
"""

@MainActor
func checkTasksEndWhenTheProgramStops() async throws {
    guard case .compiled(let compiled) = compileProgram(source: siblingTasksProgram) else {
        Issue.record("program was rejected")
        return
    }
    let live = try #require(LiveProgram(compiled, showsNavigationBars: false))
    let deadline = ContinuousClock.now + .seconds(10)
    while live.model.failure == nil || live.model.hasLiveTasks, ContinuousClock.now < deadline {
        try await Task.sleep(for: .milliseconds(10))
    }
    #expect(live.model.failure?.reason == .indexOutOfRange)
    #expect(!live.model.hasLiveTasks, "SwiftUI tasks still wait on a stopped program")
    #expect(await live.finish() == LeakReport(liveObjects: 0, liveBytes: 0))
}
