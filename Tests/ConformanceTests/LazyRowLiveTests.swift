import Engine
import EngineBytecode
import EngineHarness
import EngineSwiftUI
import EngineVM
import Foundation
import Testing

private let taskRowsProgram = """
import SwiftUI

struct Row: View {
    let number: Int

    var body: some View {
        Text(verbatim: "Row \\(number)")
            .frame(height: 30)
            .task {
                print("start", number)
                do {
                    try await Task.sleep(for: .seconds(1000))
                } catch {
                    print("cancel", number)
                }
            }
    }
}

struct ContentView: View {
    var body: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                ForEach(0..<5000, id: \\.self) { number in
                    Row(number: number)
                }
            }
        }
        .frame(width: 300, height: 200)
    }
}
"""

private let trapOnScrollProgram = """
import SwiftUI

struct Row: View {
    let number: Int
    let limits = [10, 20, 30]

    var body: some View {
        Text(verbatim: "Row \\(number) limit \\(number < 3000 ? limits[number % 3] : limits[number])")
            .frame(height: 30)
    }
}

struct ContentView: View {
    var body: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                ForEach(0..<5000, id: \\.self) { number in
                    Row(number: number)
                }
            }
        }
        .frame(width: 300, height: 200)
    }
}
"""

private func numbers(after word: String, in output: String) -> Set<Int> {
    Set(output.split(separator: "\n").compactMap { line in
        let parts = line.split(separator: " ")
        guard parts.count == 2, parts[0] == word else { return nil }
        return Int(parts[1])
    })
}

@MainActor
private func waitForOutput(_ live: LiveProgram, _ output: inout String, until isDone: (String) -> Bool) async {
    let deadline = ContinuousClock.now + .seconds(10)
    while !isDone(output), ContinuousClock.now < deadline {
        try? await Task.sleep(for: .milliseconds(20))
        output += live.session.takeOutput()
    }
}

@MainActor
func checkLazyRowTasksFollowScrolling() async throws {
    guard case .compiled(let compiled) = compileProgram(source: taskRowsProgram) else {
        Issue.record("program was rejected")
        return
    }
    let live = try #require(LiveProgram(compiled, showsNavigationBars: false))
    var output = ""
    await waitForOutput(live, &output) { numbers(after: "start", in: $0).count >= 7 }
    let first = numbers(after: "start", in: output)
    #expect(first == Set(0..<first.count) && first.count >= 7 && first.count <= 8, "\(first.sorted())")
    output = ""
    #expect(live.perform(.scroll(to: 3000)))
    await waitForOutput(live, &output) { numbers(after: "cancel", in: $0) == first }
    #expect(numbers(after: "cancel", in: output) == first)
    #expect(numbers(after: "start", in: output).allSatisfy { $0 >= 100 && $0 < 108 })
    output = ""
    #expect(live.perform(.scroll(to: 0)))
    await waitForOutput(live, &output) { numbers(after: "start", in: $0) == first }
    #expect(numbers(after: "start", in: output) == first)
    #expect(live.session.failure == nil)
    live.closeWindow()
    _ = await live.finish()
}

@MainActor
func checkATrapInARowReachedOnlyByScrolling() async throws {
    guard case .compiled(let compiled) = compileProgram(source: trapOnScrollProgram) else {
        Issue.record("program was rejected")
        return
    }
    let live = try #require(LiveProgram(compiled, showsNavigationBars: false))
    #expect(await live.waitUntilIdle())
    #expect(live.session.failure == nil)
    #expect(live.perform(.scroll(to: 30 * 2900)))
    #expect(await live.waitUntilIdle())
    #expect(live.session.failure == nil)
    #expect(live.perform(.scroll(to: 30 * 3100)))
    let deadline = ContinuousClock.now + .seconds(10)
    while live.model.failure == nil, ContinuousClock.now < deadline {
        try await Task.sleep(for: .milliseconds(20))
    }
    #expect(live.model.failure?.reason == .indexOutOfRange)
    #expect(live.model.failure?.line == 8, "\(String(describing: live.model.failure))")
    live.closeWindow()
    _ = await live.finish()
}
