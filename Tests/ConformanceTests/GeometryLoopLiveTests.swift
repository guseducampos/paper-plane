import Engine
import EngineHarness
import EngineBytecode
import EngineSwiftUI
import Foundation
import Testing

private func geometryLoopProgram(width: String, onSizeChange: String, start: String) -> String {
    """
    import SwiftUI

    struct ContentView: View {
        @State private var wide = false
        @State private var step = 0
        @State private var flips = 0
        @State private var presses = 0

        var body: some View {
            VStack {
                HStack(spacing: 0) {
                    Color.red.frame(width: \(width))
                    GeometryReader { proxy in
                        Color.blue.onChange(of: proxy.size.width) {
                            \(onSizeChange)
                            flips += 1
                        }
                    }
                }
                .frame(width: 200, height: 20)
                Button("Start") { \(start) }
                Button("Press") { presses += 1 }
                Text("flips \\(flips)")
                Text("presses \\(presses)")
            }
            .frame(width: 240, height: 160)
        }
    }
    """
}

let togglingGeometryLoop = geometryLoopProgram(width: "wide ? 100 : 50", onSizeChange: "wide.toggle()", start: "wide.toggle()")
let growingGeometryLoop = geometryLoopProgram(width: "Double(step % 150)", onSizeChange: "step += 1", start: "step += 1")

private final class GapWatch {
    var longest = Duration.zero
    var isFinished = false
    var clicks = 0
}

private func shownNumber(_ prefix: String, in root: ViewNode?) -> Int? {
    var found: Int?
    func visit(_ node: ViewNode) {
        for (argument, next) in zip(node.arguments, node.arguments.dropFirst() + [nil]) {
            switch (argument, next) {
            case (.string(prefix)?, .int(let number)?): found = number
            case (.view(let child)?, _): visit(child)
            case (.views(let children)?, _): children.forEach(visit)
            default: continue
            }
        }
    }
    root.map(visit)
    return found
}

let geometryLoopRunTime = Duration.seconds(3)
let geometryLoopGapLimit = Duration.milliseconds(40)
let geometryLoopMostRebuildsPerSecond = 125

@MainActor
func checkGeometryLoopKeepsTheMainThreadFree(_ source: String) async throws {
    guard case .compiled(let compiled) = compileProgram(source: source), let live = LiveProgram(compiled) else {
        Issue.record("engine did not produce a view")
        return
    }
    #expect(await live.waitUntilIdle())
    #expect(live.perform(.press(0)), "the start button was not pressed")
    let watch = GapWatch()
    let watcher = Task { @MainActor in
        var last = ContinuousClock.now
        while !watch.isFinished {
            let clicksBefore = watch.clicks
            try? await Task.sleep(for: .milliseconds(2))
            let now = ContinuousClock.now
            if watch.clicks == clicksBefore {
                watch.longest = max(watch.longest, now - last)
            }
            last = now
        }
    }
    let start = ContinuousClock.now
    try await Task.sleep(for: geometryLoopRunTime / 2)
    let flipsBeforePress = shownNumber("flips ", in: live.model.node) ?? 0
    watch.clicks += 1
    #expect(live.perform(.press(1)), "the press button was not pressed during the loop")
    try await Task.sleep(for: geometryLoopRunTime / 2)
    let elapsed = start.duration(to: .now)
    watch.isFinished = true
    await watcher.value
    let flips = shownNumber("flips ", in: live.model.node) ?? 0
    let seconds = Double(elapsed.components.seconds) + Double(elapsed.components.attoseconds) / 1e18
    #expect(live.model.failure == nil, "the loop stopped: \(String(describing: live.model.failure))")
    #expect(shownNumber("presses ", in: live.model.node) == 1, "a press during the loop was not handled: \(String(describing: shownNumber("presses ", in: live.model.node)))")
    #expect(flipsBeforePress > 10, "the loop did not run: \(flipsBeforePress) flips, \(flips) at the end")
    #expect(Double(flips) / seconds <= Double(geometryLoopMostRebuildsPerSecond), "\(flips) geometry-driven rebuilds in \(elapsed)")
    #expect(watch.longest < geometryLoopGapLimit, "the main thread stalled for \(watch.longest)")
    _ = await live.finish()
}

private let shortRepeatingSizeAnimation = """
import SwiftUI

struct ContentView: View {
    @State private var wide = false

    var body: some View {
        GeometryReader { proxy in
            Color.blue.overlay(Text("\\(Int(proxy.size.width))"))
        }
        .frame(width: wide ? 120 : 60, height: 30)
        .animation(.linear(duration: 0.05).repeatForever(), value: wide)
        .onAppear { wide = true }
        .frame(width: 200, height: 60)
    }
}
"""

@MainActor
func checkShortRepeatingSizeAnimationKeepsRunning() async throws {
    guard case .compiled(let compiled) = compileProgram(source: shortRepeatingSizeAnimation), let live = LiveProgram(compiled, animates: true) else {
        Issue.record("engine did not produce a view")
        return
    }
    var widths: Set<Double> = []
    let deadline = ContinuousClock.now + .seconds(3)
    while ContinuousClock.now < deadline, live.model.failure == nil {
        try await Task.sleep(for: .milliseconds(5))
        if let width = live.model.node.flatMap(readerWidth) {
            widths.insert(width)
        }
    }
    #expect(live.model.failure == nil, "a repeating size animation stopped: \(String(describing: live.model.failure))")
    #expect(widths.contains(120), "the reader never reported the animated frame's size: widths \(widths.sorted())")
    _ = await live.finish()
}

private func readerWidth(in node: ViewNode) -> Double? {
    if node.api == geometryReaderViewAPI, case .doubleBinding(_, let width)? = node.arguments.first { return width }
    for argument in node.arguments {
        switch argument {
        case .view(let child)?: if let width = readerWidth(in: child) { return width }
        case .views(let children)?:
            for child in children {
                if let width = readerWidth(in: child) { return width }
            }
        default: continue
        }
    }
    return nil
}
