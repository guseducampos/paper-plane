import AppKit
import Foundation
import SwiftUI

private let nativeTeardownPause = Duration.milliseconds(500)

func nativeSteps(fromJSON text: String) -> [InteractionStep]? {
    guard let items = try? JSONSerialization.jsonObject(with: Data(text.utf8)) as? [Any] else { return nil }
    var steps: [InteractionStep] = []
    for item in items {
        if let index = item as? Int {
            steps.append(.press(index))
        } else if let object = item as? [String: Any], let index = object["toggle"] as? Int, let value = object["to"] as? Bool {
            steps.append(.toggle(index, to: value))
        } else if let object = item as? [String: Any], let index = object["type"] as? Int, let text = object["text"] as? String {
            steps.append(.type(index, text: text))
        } else {
            return nil
        }
    }
    return steps
}

private func nativeRepeated(_ step: InteractionStep, round: Int) -> InteractionStep {
    guard case .type(let index, let text) = step else { return step }
    return .type(index, text: perfRepeatedStepText(text, round: round))
}

@MainActor
private func nativeShow(_ view: some View, prefix: String) -> LiveSnapshot {
    let live = LiveSnapshot(view)
    perfLine("\(prefix)draw", perfMilliseconds(live.firstDraw))
    perfLine("\(prefix)first", perfMilliseconds(live.firstDraw))
    return live
}

@MainActor
func runNativePerf(_ makeView: () -> some View) async -> Int32 {
    perfLine("start_to_main", perfMillisecondsSinceProcessStart())
    let arguments = CommandLine.arguments
    guard arguments.count >= 2, let steps = nativeSteps(fromJSON: arguments[1]) else {
        FileHandle.standardError.write(Data("usage: program <steps.json> [repeats]\n".utf8))
        return 2
    }
    let repeats = arguments.count >= 3 ? max(0, Int(arguments[2]) ?? 0) : 0
    let activity = ProcessInfo.processInfo.beginActivity(options: [.userInitiated, .latencyCritical], reason: "timing")
    defer { ProcessInfo.processInfo.endActivity(activity) }
    perfStartApplication()
    perfLine("before_show", perfMillisecondsSinceProcessStart())
    let entry = perfStampNextRunLoopEntry()
    let live = nativeShow(makeView(), prefix: "")
    perfLine("cold", perfTakeRunLoopEntryStamp(entry))
    perfLine("cold_settled", perfMillisecondsSinceProcessStart())
    perfLine("window", Double(live.contentBounds.width), Double(live.contentBounds.height))
    perfUsageLines("first", perfOwnUsage())
    for (index, step) in steps.enumerated() {
        guard let timing = await live.measure(step) else {
            FileHandle.standardError.write(Data("step \(step) found no control or did not finish\n".utf8))
            return 1
        }
        perfLine("step", Double(index), perfMilliseconds(timing.total), perfMilliseconds(timing.longestStall))
    }
    perfUsageLines("steps", perfOwnUsage())
    if repeats > 0 {
        print("repeat_start")
        fflush(stdout)
        var skipped = 0
        for round in 0..<repeats {
            for step in steps {
                if await live.measure(nativeRepeated(step, round: round)) == nil {
                    skipped += 1
                }
            }
        }
        print("repeat_skipped \(skipped)")
        print("repeat_end")
        fflush(stdout)
    }
    live.finish()
    try? await Task.sleep(for: nativeTeardownPause)
    let warmStart = perfMillisecondsSinceProcessStart()
    let warmEntry = perfStampNextRunLoopEntry()
    let warm = nativeShow(makeView(), prefix: "warm_")
    perfLine("warm_total", perfTakeRunLoopEntryStamp(warmEntry) - warmStart)
    perfUsageLines("warm", perfOwnUsage())
    warm.finish()
    return 0
}
