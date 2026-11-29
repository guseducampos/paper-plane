import Engine
import EngineHarness
import EngineSwiftUI
import Foundation
import Testing

private let sixWritingRowsProgram = """
import SwiftUI

struct ContentView: View {
    @State private var shows = false
    @State private var count = 0

    var body: some View {
        VStack(spacing: 0) {
            Button("Show") { shows = true }
            Text("count \\(count)")
            if shows {
                ForEach(0..<6, id: \\.self) { index in
                    Text("row \\(index)")
                        .onAppear {
                            print("appear \\(index) sees \\(count)")
                            count += 1
                        }
                }
            }
        }
        .frame(width: 300, height: 300, alignment: .top)
    }
}
"""

@MainActor
func checkOnAppearWritesOfOneUpdateRenderOnceInsideTheNextPass() async throws {
    guard case .compiled(let compiled) = compileProgram(source: sixWritingRowsProgram) else {
        Issue.record("program was rejected")
        return
    }
    let live = try #require(LiveProgram(compiled, showsNavigationBars: false))
    #expect(await live.waitUntilIdle())
    let renders = live.session.rootViewRenders
    let inAPass = live.model.updatesRenderedInAPass
    let outside = live.model.updatesRenderedOutsideAPass
    #expect(live.perform(.press(0)))
    #expect(await live.waitUntilIdle())
    #expect(live.session.rootViewRenders - renders == 2, "the press and the six onAppear writes rendered \(live.session.rootViewRenders - renders) times")
    #expect(live.model.updatesRenderedInAPass - inAPass == 2)
    #expect(live.model.updatesRenderedOutsideAPass - outside == 0)
    #expect(live.session.takeOutput() == (0..<6).reversed().map { "appear \($0) sees \(5 - $0)\n" }.joined())
    #expect(await live.finish() == LeakReport(liveObjects: 0, liveBytes: 0))
}

private let restingUpdateProgram = """
import SwiftUI

struct ContentView: View {
    @State private var shows = false
    @State private var count = 0
    @State private var taps = 0

    var body: some View {
        VStack(spacing: 0) {
            Button("Show") {
                print("show")
                shows = true
            }
            Button("Tap") {
                print("tap sees \\(count)")
                taps += 1
            }
            Text("count \\(count) taps \\(taps)")
            if shows {
                ForEach(0..<10, id: \\.self) { index in
                    Text("row \\(index)")
                        .frame(height: 20)
                        .onAppear {
                            print("appear \\(index) sees \\(count) busy \\(busy(index))")
                            count += 1
                        }
                }
            }
        }
        .onChange(of: count) { old, new in print("onChange count \\(old)->\\(new)") }
        .frame(width: 300, height: 400, alignment: .top)
    }

    private func busy(_ seed: Int) -> Int {
        var sum = seed
        for index in 0..<120_000 {
            sum = (sum + index) % 1_000_003
        }
        return sum % 10
    }
}
"""

@MainActor
func checkAClickDuringARestingUpdateRunsAfterIt() async throws {
    guard case .compiled(let compiled) = compileProgram(source: restingUpdateProgram) else {
        Issue.record("program was rejected")
        return
    }
    let live = try #require(LiveProgram(compiled, showsNavigationBars: false))
    #expect(await live.waitUntilIdle())
    #expect(live.perform(.press(0)))
    let deadline = ContinuousClock.now + .seconds(10)
    while !live.session.isHandlingABatch, live.model.isSettled == false, ContinuousClock.now < deadline {
        await Task.yield()
    }
    #expect(live.perform(.press(1)))
    #expect(await live.waitUntilIdle())
    let lines = live.session.takeOutput().split(separator: "\n").map(String.init)
    let appears = lines.filter { $0.hasPrefix("appear ") }.map { $0.split(separator: " ").prefix(4).joined(separator: " ") }
    #expect(appears == (0..<10).reversed().map { "appear \($0) sees \(9 - $0)" })
    let tap = try #require(lines.firstIndex { $0.hasPrefix("tap") })
    #expect(lines[tap] == "tap sees 10")
    #expect(lines.lastIndex { $0.hasPrefix("appear ") }.map { $0 < tap } == true)
    #expect(lines.filter { $0.hasPrefix("onChange") } == ["onChange count 0->10"])
    #expect(await live.finish() == LeakReport(liveObjects: 0, liveBytes: 0))
}
