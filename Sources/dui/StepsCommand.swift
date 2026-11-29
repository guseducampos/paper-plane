import Engine
import EngineHarness
import Foundation
import ViewSnapshot

let stepsIdleLimit = Duration.seconds(30)

@MainActor
func steps(_ path: String, steps json: String, into directory: String) -> Int32 {
    guard let source = readSource(path) else { return 2 }
    guard let steps = try? JSONDecoder().decode([InteractionStep].self, from: Data(json.utf8)) else {
        printError("cannot read the steps \(json)")
        return 2
    }
    guard case .compiled(let compiled) = compileProgram(source: source) else {
        return check(path, policy: .none)
    }
    guard let live = LiveProgram(compiled, showsNavigationBars: false, capabilities: capabilityAccess, lazyRowLimits: .stepsOnly) else {
        printError("\(path) has no struct ContentView: View, or it stopped while building")
        return 1
    }
    var problems: [String] = []
    do {
        try FileManager.default.createDirectory(atPath: directory, withIntermediateDirectories: true)
    } catch {
        printError("cannot create \(directory): \(error)")
        return 2
    }
    if !waitFor({ await live.waitUntilIdle(limit: stepsIdleLimit) }) {
        problems.append("the first frame did not settle")
    }
    var images = [live.image()]
    for step in steps {
        if !live.perform(step) {
            problems.append("step \(step) found no control")
        }
        if !waitFor({ await live.waitUntilIdle(limit: stepsIdleLimit) }) {
            problems.append("step \(step) did not settle")
        }
        images.append(live.image())
    }
    live.closeWindow()
    _ = waitFor { await live.waitUntilIdle(limit: stepsIdleLimit) }
    print(live.session.takeOutput(), terminator: "")
    let failure = live.session.failure
    let leaks = waitFor { await live.finish() }
    if leaks != LeakReport(liveObjects: 0, liveBytes: 0) {
        problems.append("the session leaked \(leaks.liveObjects) objects, \(leaks.liveBytes) bytes")
    }
    for (index, image) in images.enumerated() {
        let file = URL(fileURLWithPath: directory).appending(path: "\(index).png")
        guard let image, (try? image.write(to: file)) != nil else {
            problems.append("no image for step \(index)")
            continue
        }
    }
    if let failure {
        problems.append("\(path):\(failure.line): trap: \(failure.message)")
    }
    problems.forEach(printError)
    return problems.isEmpty ? 0 : 1
}
