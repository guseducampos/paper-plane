import Engine
import EngineHarness
import EngineSwiftUI
import EngineVM
import Foundation
import Testing

private func texts(in root: ViewNode?) -> [String] {
    var found: [String] = []
    func visit(_ node: ViewNode) {
        for argument in node.arguments {
            switch argument {
            case .string(let text)?: found.append(text)
            case .int(let value)?: found.append(String(value))
            case .view(let child)?: visit(child)
            case .views(let children)?: children.forEach(visit)
            default: continue
            }
        }
    }
    root.map(visit)
    return found
}

@MainActor
private func waitUntil(_ limit: Duration, _ condition: () -> Bool) async -> Bool {
    let deadline = ContinuousClock.now + limit
    while !condition() {
        guard ContinuousClock.now < deadline else { return false }
        try? await Task.sleep(for: .milliseconds(5))
    }
    return true
}

@MainActor
private func liveProgram(_ source: String, network: NetworkAccess = .none) throws -> LiveProgram? {
    guard case .compiled(let compiled) = compileProgram(source: source) else {
        Issue.record("program was rejected")
        return nil
    }
    return try #require(LiveProgram(compiled, showsNavigationBars: false, network: network))
}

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
    #expect(live.model.updatesRenderedInAPass - inAPass == 1, "the six onAppear writes rendered outside SwiftUI's pass")
    #expect(live.model.updatesRenderedOutsideAPass - outside == 1, "the press did not render right after its batch, as a click did before updates rendered in a pass")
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
    while !live.session.isHandlingABatch, ContinuousClock.now < deadline {
        await Task.yield()
    }
    #expect(live.session.isHandlingABatch, "the onAppear batches ended before the click")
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

private let spinningTasksProgram = """
import SwiftUI

struct ContentView: View {
    @State private var ticks = 0

    var body: some View {
        Text("ticks \\(ticks)")
            .task { await spin(0) }
            .task { await spin(1) }
    }

    func spin(_ seed: Int) async {
        while !Task.isCancelled {
            var sum = seed
            for index in 0..<300_000 {
                sum = (sum + index) % 1_000_003
            }
            ticks += 1 + sum % 1
            try? await Task.sleep(for: .milliseconds(1))
        }
    }
}
"""

@MainActor
func checkUnattendedBatchesThatNeverStopStillRender() async throws {
    guard let live = try liveProgram(spinningTasksProgram) else { return }
    let rendered = live.model.updatesRenderedInAPass + live.model.updatesRenderedOutsideAPass
    let moved = await waitUntil(.seconds(5)) { texts(in: live.model.node).joined() != "ticks 0" }
    let shown = texts(in: live.model.node)
    #expect(moved, "two tasks that keep the model draining left the screen on \(shown) for five seconds")
    #expect(live.model.updatesRenderedInAPass + live.model.updatesRenderedOutsideAPass > rendered)
    #expect(live.session.failure == nil)
    live.closeWindow()
    _ = await live.finish()
}

private let fastTimerProgram = """
import SwiftUI

struct ContentView: View {
    @State private var ticks = 0
    let timer = Timer.publish(every: 0.01, on: .main, in: .common).autoconnect()

    var body: some View {
        Text("ticks \\(ticks)")
            .onReceive(timer) { _ in
                var sum = 0
                for index in 0..<600_000 {
                    sum = (sum + index) % 1_000_003
                }
                ticks += 1 + sum % 1
            }
    }
}
"""

@MainActor
func checkATimerFasterThanItsBatchesStillRenders() async throws {
    guard let live = try liveProgram(fastTimerProgram) else { return }
    let moved = await waitUntil(.seconds(10)) { texts(in: live.model.node).joined() != "ticks 0" }
    #expect(moved, "a timer whose ticks arrive faster than their batches finish left the screen on \(texts(in: live.model.node)) for ten seconds")
    #expect(live.session.failure == nil)
    live.closeWindow()
    _ = await live.finish()
}

private final class AnsweringTransport: NetworkTransport, @unchecked Sendable {
    private struct Done: NetworkCancellable {
        func cancel() {}
    }

    func send(
        _ request: NetworkRequest,
        limits: NetworkLimits,
        allowsRedirect: @escaping @Sendable (URL) -> Bool,
        completion: @escaping @Sendable (NetworkResponse) -> Void
    ) -> any NetworkCancellable {
        let url = request.url
        DispatchQueue.global().async { completion(.success(status: 200, body: Data("ok".utf8), url: url)) }
        return Done()
    }

    func invalidate() {}
}

private let answersDuringARestProgram = """
import SwiftUI

struct ContentView: View {
    @State private var fetched = 0
    @State private var spins = 0

    var body: some View {
        Text("fetched \\(fetched)")
            .task {
                while !Task.isCancelled {
                    var sum = 0
                    for index in 0..<300_000 {
                        sum = (sum + index) % 1_000_003
                    }
                    spins += 1 + sum % 1
                    try? await Task.sleep(for: .milliseconds(1))
                }
            }
            .task {
                while !Task.isCancelled {
                    guard let url = URL(string: "https://api.example.com/value"),
                          let (data, _) = try? await URLSession.shared.data(from: url) else { return }
                    fetched += data.count / 2
                }
            }
    }
}
"""

@MainActor
func checkANetworkAnswerDuringARestStillRenders() async throws {
    let access = NetworkAccess(policy: NetworkPolicy(allowedHosts: ["api.example.com"]), transport: AnsweringTransport())
    guard let live = try liveProgram(answersDuringARestProgram, network: access) else { return }
    let moved = await waitUntil(.seconds(5)) { texts(in: live.model.node).joined() != "fetched 0" }
    #expect(moved, "network answers that arrive while another task's batches rest left the screen on \(texts(in: live.model.node)) for five seconds")
    #expect(live.session.failure == nil)
    live.closeWindow()
    _ = await live.finish()
}

private let taskThatNeverAwaitsProgram = """
import SwiftUI

struct ContentView: View {
    @State private var ticks = 0

    var body: some View {
        Text("ticks \\(ticks)")
            .task {
                for round in 0..<20 {
                    var sum = round
                    for index in 0..<100_000 {
                        sum = (sum + index) % 1_000_003
                    }
                    ticks += 1 + sum % 1
                }
            }
    }
}
"""

@MainActor
func checkATaskThatNeverAwaitsRendersWhenItsBatchEnds() async throws {
    guard let live = try liveProgram(taskThatNeverAwaitsProgram) else { return }
    var seen: Set<String> = []
    let deadline = ContinuousClock.now + .seconds(30)
    while !live.model.isSettled || texts(in: live.model.node).joined() == "ticks 0", ContinuousClock.now < deadline {
        seen.insert(texts(in: live.model.node).joined())
        try? await Task.sleep(for: .milliseconds(1))
    }
    seen.insert(texts(in: live.model.node).joined())
    #expect(texts(in: live.model.node).joined() == "ticks 20")
    #expect(seen == ["ticks 0", "ticks 20"], "a task that never awaits showed \(seen.sorted()), where a swiftc build, whose main thread it holds, shows only the first and the last value")
    #expect(live.session.failure == nil)
    #expect(await live.finish() == LeakReport(liveObjects: 0, liveBytes: 0))
}

private let twoGroupsAcrossARestProgram = """
import SwiftUI

struct ContentView: View {
    @State private var shows = false
    @State private var count = 0
    @State private var taps = 0

    var body: some View {
        VStack(spacing: 0) {
            Button("Show") { shows = true }
            Button("Tap") {
                print("tap sees \\(count)")
                taps += 1
            }
            Text("count \\(count) taps \\(taps)")
            if shows {
                ForEach(0..<6, id: \\.self) { index in
                    Text("row \\(index)").frame(height: 20)
                        .onAppear {
                            print("appear \\(index) busy \\(busy(index))")
                            if index < 3 { withAnimation(.linear(duration: 0.2)) { count += 1 } } else { count += 1 }
                        }
                }
            }
        }
        .onChange(of: count) { old, new in print("onChange count \\(old)->\\(new)") }
        .frame(width: 400, height: 520, alignment: .top)
    }

    private func busy(_ seed: Int) -> Int {
        var sum = seed
        for index in 0..<200_000 {
            sum = (sum + index) % 1_000_003
        }
        return sum % 10
    }
}
"""

@MainActor
func checkAClickDuringARestingUpdateOfTwoGroupsKeepsTheirOrder() async throws {
    guard let live = try liveProgram(twoGroupsAcrossARestProgram) else { return }
    #expect(await live.waitUntilIdle())
    #expect(live.perform(.press(0)))
    #expect(await waitUntil(.seconds(10)) { live.session.isHandlingABatch })
    #expect(live.session.isHandlingABatch, "the onAppear batches ended before the click")
    #expect(live.perform(.press(1)))
    #expect(await live.waitUntilIdle())
    let lines = live.session.takeOutput().split(separator: "\n").map(String.init)
    #expect(lines.filter { $0.hasPrefix("onChange") } == ["onChange count 0->3", "onChange count 3->6"], "\(lines)")
    let tap = try #require(lines.firstIndex { $0.hasPrefix("tap") })
    #expect(lines[tap] == "tap sees 6")
    #expect(lines.lastIndex { $0.hasPrefix("appear ") }.map { $0 < tap } == true)
    #expect(await live.finish() == LeakReport(liveObjects: 0, liveBytes: 0))
}

private let rowsBesideAHeavyRenderProgram = """
import SwiftUI

struct ContentView: View {
    @State private var heavy = false

    var body: some View {
        VStack(spacing: 0) {
            Button("Heavy") { heavy = true }
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(0..<1000, id: \\.self) { number in
                        Text(verbatim: "Row \\(number)")
                            .frame(width: 140, height: 30)
                    }
                }
            }
            .frame(height: 200)
            Text("total \\(total % 1)")
        }
        .frame(width: 150)
    }

    private var total: Int {
        guard heavy else { return 0 }
        var sum = 0
        for index in 0..<3_000_000 {
            sum = (sum + index) % 1_000_003
        }
        return sum
    }
}
"""

@MainActor
func checkARowDeferredDuringARenderIsBuiltAfterIt() async throws {
    guard let reference = try liveProgram(rowsBesideAHeavyRenderProgram) else { return }
    #expect(await reference.waitUntilIdle())
    #expect(reference.perform(.press(0)))
    #expect(await reference.waitUntilIdle())
    #expect(reference.perform(.scroll(to: 600)))
    #expect(await reference.waitUntilIdle())
    let expected = reference.image()
    _ = await reference.finish()

    guard let live = try liveProgram(rowsBesideAHeavyRenderProgram) else { return }
    #expect(await live.waitUntilIdle())
    #expect(live.perform(.press(0)))
    #expect(await waitUntil(.seconds(10)) { live.session.isHandlingABatch })
    #expect(live.session.isHandlingABatch, "the heavy render ended before the scroll")
    #expect(live.perform(.scroll(to: 600)))
    #expect(await live.waitUntilIdle())
    #expect(expected != nil && live.image() == expected, "rows scrolled into view while the render rested stayed blank")
    #expect(live.session.failure == nil)
    _ = await live.finish()
}
