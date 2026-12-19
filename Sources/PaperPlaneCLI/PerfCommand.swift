import Engine
import EngineHarness
import Foundation
import ViewSnapshot

private let perfTeardownPause = Duration.milliseconds(500)

@MainActor
func perf(_ path: String, steps json: String, repeats: Int) -> Int32 {
    perfLine("start_to_main", perfMillisecondsSinceProcessStart())
    guard let source = readSource(path) else { return 2 }
    guard let steps = try? JSONDecoder().decode([InteractionStep].self, from: Data(json.utf8)) else {
        printError("cannot read the steps \(json)")
        return 2
    }
    let failure = waitFor { await perfSession(source: source, steps: steps, repeats: repeats) }
    guard let failure else { return 0 }
    printError("\(path): \(failure)")
    return 1
}

@MainActor
private func perfCompile(_ source: String, key: String) -> CompiledProgram? {
    let start = ContinuousClock.now
    guard case .compiled(let compiled) = compileProgram(source: source) else { return nil }
    perfLine(key, perfMilliseconds(start.duration(to: .now)))
    return compiled
}

@MainActor
private func perfShow(_ compiled: CompiledProgram, prefix: String) -> LiveProgram? {
    guard let live = LiveProgram(compiled) else { return nil }
    perfLine("\(prefix)build", perfMilliseconds(live.build))
    perfLine("\(prefix)draw", perfMilliseconds(live.firstFrame - live.build))
    perfLine("\(prefix)first", perfMilliseconds(live.firstFrame))
    return live
}

@MainActor
private func perfSession(source: String, steps: [InteractionStep], repeats: Int) async -> String? {
    let activity = ProcessInfo.processInfo.beginActivity(options: [.userInitiated, .latencyCritical], reason: "timing")
    defer { ProcessInfo.processInfo.endActivity(activity) }
    perfStartApplication()
    guard let compiled = perfCompile(source, key: "compile") else { return "the engine rejected the program" }
    perfLine("before_show", perfMillisecondsSinceProcessStart())
    let entry = perfStampNextRunLoopEntry()
    guard let live = perfShow(compiled, prefix: "") else { return "the program produced no view" }
    perfLine("cold", perfTakeRunLoopEntryStamp(entry))
    perfLine("cold_settled", perfMillisecondsSinceProcessStart())
    perfLine("window", Double(live.contentBounds.width), Double(live.contentBounds.height))
    perfUsageLines("first", perfOwnUsage())
    for (index, step) in steps.enumerated() {
        let before = live.model.node
        guard let timing = await live.measure(step) else { return "step \(step) found no control or did not finish" }
        guard live.model.node != before else { return "step \(step) changed nothing" }
        perfLine("step", Double(index), perfMilliseconds(timing.total), perfMilliseconds(timing.longestStall))
    }
    perfUsageLines("steps", perfOwnUsage())
    if repeats > 0 {
        print("repeat_start")
        fflush(stdout)
        for round in 0..<repeats {
            for step in steps {
                guard await live.measure(perfRepeated(step, round: round)) != nil else { return "repeated step \(step) did not finish" }
            }
        }
        print("repeat_end")
        fflush(stdout)
    }
    let leftover = await live.finish()
    guard leftover == LeakReport(liveObjects: 0, liveBytes: 0) else { return "the session leaked \(leftover.liveObjects) objects" }
    try? await Task.sleep(for: perfTeardownPause)
    let warmStart = perfMillisecondsSinceProcessStart()
    guard let warmCompiled = perfCompile(source, key: "warm_compile") else { return "the engine rejected the program" }
    let warmEntry = perfStampNextRunLoopEntry()
    guard let warm = perfShow(warmCompiled, prefix: "warm_") else { return "the program produced no view" }
    perfLine("warm_total", perfTakeRunLoopEntryStamp(warmEntry) - warmStart)
    perfUsageLines("warm", perfOwnUsage())
    _ = await warm.finish()
    return nil
}

private func perfRepeated(_ step: InteractionStep, round: Int) -> InteractionStep {
    guard case .type(let index, let text) = step else { return step }
    return .type(index, text: perfRepeatedStepText(text, round: round))
}
