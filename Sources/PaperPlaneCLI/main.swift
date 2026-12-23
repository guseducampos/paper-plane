import EngineHarness
import EngineSwiftUI
import ViewSnapshot
import Engine
import Foundation

func printError(_ message: String) {
    FileHandle.standardError.write(Data((message + "\n").utf8))
}

func report(_ diagnostics: [Diagnostic], file: String) {
    for diagnostic in diagnostics {
        let suggestion = diagnostic.alternative.map { " (\($0))" } ?? ""
        printError("\(diagnostic.file ?? file):\(diagnostic.line):\(diagnostic.column): \(diagnostic.code.rawValue): \(diagnostic.item)\(suggestion)")
    }
}

func readSource(_ path: String) -> String? {
    guard let source = try? String(contentsOfFile: path, encoding: .utf8) else {
        printError("cannot read \(path)")
        return nil
    }
    return source
}

func readIncludedFiles(_ inputs: LibraryInputs, packages: [DesignSystemPackage]) -> [SourceFile]? {
    guard let modules = readModules(inputs.modules) else { return nil }
    var collected = packages.flatMap(\.files) + modules
    let manager = FileManager.default
    for path in inputs.files {
        var isDirectory: ObjCBool = false
        guard manager.fileExists(atPath: path, isDirectory: &isDirectory) else {
            printError("cannot read \(path)")
            return nil
        }
        if isDirectory.boolValue {
            guard let items = try? manager.contentsOfDirectory(atPath: path) else {
                printError("cannot read \(path)")
                return nil
            }
            for item in items.sorted() where item.hasSuffix(".swift") {
                let full = (path as NSString).appendingPathComponent(item)
                guard let content = readSource(full) else { return nil }
                collected.append(SourceFile(name: full, content: content, isLibrary: true))
            }
        } else {
            guard let content = readSource(path) else { return nil }
            collected.append(SourceFile(name: path, content: content, isLibrary: true))
        }
    }
    return collected
}

func compileInput(_ path: String, includes: LibraryInputs, platform: TargetPlatform = .current, manifest: HostManifest? = nil) -> (result: CompileResult, timings: CompileTimings, lineCount: Int)? {
    guard let entrySource = readSource(path) else { return nil }
    if includes.isEmpty {
        let rawLines = entrySource.split(separator: "\n", omittingEmptySubsequences: false).count
        let lines = entrySource.isEmpty ? 0 : rawLines - (entrySource.hasSuffix("\n") ? 1 : 0)
        let (result, timings) = compileProgramTimed(source: entrySource, platform: platform, manifest: manifest)
        return (result, timings, lines)
    }
    guard let packages = readPackages(includes.packages), !refuseRepeatedModules(packages: packages, moduleDirectories: includes.modules),
          var files = readIncludedFiles(includes, packages: packages) else { return nil }
    files.append(SourceFile(name: path, content: entrySource, isLibrary: false))
    var totalLines = 0
    for file in files {
        let rawLines = file.content.split(separator: "\n", omittingEmptySubsequences: false).count
        totalLines += file.content.isEmpty ? 0 : rawLines - (file.content.hasSuffix("\n") ? 1 : 0)
    }
    guard let resources = readAllResources(includes, packages: packages) else { return nil }
    let (result, timings) = compileProgramTimed(files: files, resources: resources, platform: platform, manifest: manifest)
    return (result, timings, totalLines)
}

func run(_ path: String, includes: LibraryInputs = LibraryInputs(), policy: NetworkPolicy) -> Int32 {
    guard let compiledInput = compileInput(path, includes: includes) else { return 2 }
    switch compiledInput.result {
    case .rejected(let diagnostics):
        report(diagnostics, file: path)
        return 1
    case .compiled(let compiled):
        if compiled.hasRootView {
            return runView(compiled, path: path)
        }
        let transport = policy == .none ? nil : URLSessionTransport(limits: policy.limits)
        let result = execute(compiled, network: NetworkAccess(policy: policy, transport: transport), capabilities: capabilityAccess)
        transport?.invalidate()
        print(result.output, terminator: "")
        for refusal in result.networkRefusals {
            printError("\(path): network refused: \(refusal.url) (\(refusal.reason))")
        }
        for refusal in result.capabilityRefusals {
            printError("\(path): \(refusal.capability.rawValue) refused (\(refusal.reason))")
        }
        switch result.outcome {
        case .completed:
            return 0
        case .trapped(let trap):
            printError("\(trap.file ?? path):\(trap.line):\(trap.column): trap: \(trap.reason)")
            return 1
        case .rejected(let diagnostics):
            report(diagnostics, file: path)
            return 1
        }
    }
}

func runView(_ compiled: CompiledProgram, path: String) -> Int32 {
    let session = ProgramSession(compiled, capabilities: capabilityAccess)
    print(session.takeOutput(), terminator: "")
    for refusal in session.capabilityRefusals {
        printError("\(path): \(refusal.capability.rawValue) refused (\(refusal.reason))")
    }
    for refusal in session.networkRefusals {
        printError("\(path): network refused: \(refusal.url) (\(refusal.reason))")
    }
    let failure = session.failure
    _ = session.close()
    guard let failure else { return 0 }
    printError("\(failure.file ?? path):\(failure.line):\(failure.column): trap: \(failure.message)")
    return 1
}

func check(_ path: String, includes: LibraryInputs = LibraryInputs(), policy: NetworkPolicy, platform: TargetPlatform = .current, manifest: HostManifest? = nil) -> Int32 {
    guard let compiledInput = compileInput(path, includes: includes, platform: platform, manifest: manifest) else { return 2 }
    switch compiledInput.result {
    case .compiled(let compiled):
        for warning in compiled.networkWarnings(for: policy) {
            let host = warning.host.map { " (allow it with --allow-host \($0), or change the URL)" } ?? ""
            printError("\(warning.file ?? path):\(warning.line):\(warning.column): warning: networkNotAllowed: \(warning.url) \(warning.reason)\(host)")
        }
        return 0
    case .rejected(let diagnostics):
        report(diagnostics, file: path)
        return 1
    }
}

func milliseconds(since start: ContinuousClock.Instant) -> Double {
    milliseconds(start.duration(to: .now))
}

func milliseconds(_ duration: Duration) -> Double {
    let components = duration.components
    return Double(components.seconds) * 1000 + Double(components.attoseconds) / 1e15
}

struct UISamples {
    var firstFrames: [Double] = []
    var presses: [Double] = []
    var longestStall: Double = 0
}

@MainActor
func measureUI(_ compiled: CompiledProgram) async -> UISamples {
    var samples = UISamples()
    for _ in 0..<5 {
        guard let live = LiveProgram(compiled) else { return samples }
        samples.firstFrames.append(milliseconds(live.firstFrame))
        _ = await live.finish()
        try? await Task.sleep(for: teardownPause)
    }
    guard let live = LiveProgram(compiled) else { return samples }
    for _ in 0..<5 {
        guard let timing = await live.measure(.press(0)) else { break }
        samples.presses.append(milliseconds(timing.total))
        samples.longestStall = max(samples.longestStall, milliseconds(timing.longestStall))
    }
    _ = await live.finish()
    return samples
}

private let teardownPause = Duration.milliseconds(500)

@MainActor
func waitFor<Result>(_ work: @escaping @MainActor () async -> Result) -> Result {
    var result: Result?
    Task { result = await work() }
    while true {
        if let result { return result }
        RunLoop.main.run(mode: .default, before: Date(timeIntervalSinceNow: 0.01))
    }
}

func median(_ samples: [Double]) -> Double {
    samples.sorted()[samples.count / 2]
}

func benchmark(_ path: String, includes: LibraryInputs = LibraryInputs(), engineOnly: Bool = false) -> Int32 {
    guard let source = readSource(path), let packages = readPackages(includes.packages), !refuseRepeatedModules(packages: packages, moduleDirectories: includes.modules) else { return 2 }
    var multiFiles: [SourceFile]?
    var lines = 0
    if includes.isEmpty {
        let rawLines = source.split(separator: "\n", omittingEmptySubsequences: false).count
        lines = source.isEmpty ? 0 : rawLines - (source.hasSuffix("\n") ? 1 : 0)
    } else {
        guard var included = readIncludedFiles(includes, packages: packages) else { return 2 }
        included.append(SourceFile(name: path, content: source, isLibrary: false))
        for file in included {
            let rawLines = file.content.split(separator: "\n", omittingEmptySubsequences: false).count
            lines += file.content.isEmpty ? 0 : rawLines - (file.content.hasSuffix("\n") ? 1 : 0)
        }
        multiFiles = included
    }
    guard let resources = readAllResources(includes, packages: packages) else { return 2 }
    var compileSamples: [Double] = []
    var compiled: CompiledProgram?
    var parseSamples: [Double] = []
    var resolveSamples: [Double] = []
    var emitSamples: [Double] = []
    for _ in 0..<50 {
        let start = ContinuousClock.now
        let (result, timings) = multiFiles.map { compileProgramTimed(files: $0, resources: resources) } ?? compileProgramTimed(source: source)
        compileSamples.append(milliseconds(since: start))
        parseSamples.append(milliseconds(timings.parse))
        resolveSamples.append(milliseconds(timings.resolve))
        emitSamples.append(milliseconds(timings.emit))
        if case .compiled(let program) = result {
            compiled = program
        } else if case .rejected(let diagnostics) = result {
            report(diagnostics, file: path)
            return 1
        }
    }
    var runSamples: [Double] = []
    if let compiled {
        for _ in 0..<5 {
            let start = ContinuousClock.now
            let result = execute(compiled)
            runSamples.append(milliseconds(since: start))
            if case .trapped(let trap) = result.outcome {
                printError("\(path):\(trap.line):\(trap.column): trap: \(trap.reason)")
                return 1
            }
        }
    }
    var viewSamples: [Double] = []
    var rebuildSamples: [Double] = []
    if let compiled, compiled.hasRootView {
        for _ in 0..<5 {
            let start = ContinuousClock.now
            let evaluated = evaluateRootView(compiled, lazyRows: .onDemand)
            switch evaluated.outcome {
            case .rendered:
                viewSamples.append(milliseconds(since: start))
            case .trapped(let trap):
                printError("\(path):\(trap.line):\(trap.column): trap: \(trap.reason)")
                return 1
            case .noRootView:
                break
            }
        }
        let session = ProgramSession(compiled, lazyRows: .onDemand)
        for _ in 0..<5 {
            guard case .rendered(let node) = session.outcome, let action = EngineControls.actionID(at: 0, in: node) else { break }
            let start = ContinuousClock.now
            session.perform(action: action)
            rebuildSamples.append(milliseconds(since: start))
            if case .trapped(let trap) = session.outcome {
                _ = session.close()
                printError("\(path):\(trap.line):\(trap.column): trap: \(trap.reason)")
                return 1
            }
        }
        _ = session.close()
    }
    var viewText = viewSamples.isEmpty ? "" : ", view median \(median(viewSamples)) ms"
    viewText += rebuildSamples.isEmpty ? "" : ", rebuild median \(median(rebuildSamples)) ms"
    if let compiled, compiled.hasRootView, !engineOnly {
        let ui = MainActor.assumeIsolated { waitFor { await measureUI(compiled) } }
        viewText += ui.firstFrames.isEmpty ? "" : ", first frame median \(median(ui.firstFrames)) ms"
        viewText += ui.presses.isEmpty ? "" : ", press to frame median \(median(ui.presses)) ms, longest stall \(ui.longestStall) ms"
    }
    let stages = "parse \(median(parseSamples)), resolve \(median(resolveSamples)), emit \(median(emitSamples))"
    print("\(lines) lines: compile median \(median(compileSamples)) ms (\(stages)), run median \(median(runSamples)) ms\(viewText)")
    return 0
}

@MainActor
func render(_ path: String, includes: LibraryInputs = LibraryInputs(), to imagePath: String, live: Bool, size: CGSize?) -> Int32 {
    guard let compiledInput = compileInput(path, includes: includes) else { return 2 }
    guard case .compiled(let compiled) = compiledInput.result else {
        return check(path, includes: includes, policy: .none)
    }
    if live || size != nil || compiled.usesTasks {
        return renderAfterTasksSettle(compiled, path: path, to: imagePath, size: size)
    }
    let (result, drawing) = evaluateRootView(compiled) { _, session -> (written: Bool, layoutStop: TrapReason?) in
        let drawShape: @MainActor (Int, Int, CGRect) -> [Double] = { session.shapePath(action: $0, fingerprint: $1, in: $2) }
        let drawCanvas: @MainActor (Int, Int, CGSize) -> CanvasDrawing = { session.canvasDrawing(action: $0, fingerprint: $1, size: $2) }
        let settled = drawSettled(session) { node, report, stop in
            writeSnapshot(of: InterpretedView(node: node, drawShape: drawShape, drawCanvas: drawCanvas, reportGeometry: report, recordLayoutStop: stop, lazyRows: session.lazyRowHandlers, packageResources: session.packageResources), toPath: imagePath)
        }
        if settled?.isSettled == false {
            printError("GeometryReader sizes did not settle within \(maximumSettlingDraws) draws")
        }
        return (settled?.drawn ?? false, settled?.layoutStop)
    }
    print(result.output, terminator: "")
    switch result.outcome {
    case .rendered:
        if let stop = drawing.layoutStop {
            try? FileManager.default.removeItem(atPath: imagePath)
            printError("\(path): trap: \(stop.message)")
            return 1
        }
        guard drawing.written else {
            printError("no image for \(imagePath): the view is too large or the file cannot be written")
            return 1
        }
        return 0
    case .noRootView:
        printError("\(path) has no struct ContentView: View")
        return 1
    case .trapped(let trap):
        printError("\(path):\(trap.line): trap: \(trap.reason)")
        return 1
    }
}

func windowSize(_ text: String) -> CGSize? {
    let parts = text.split(separator: "x").compactMap { Int($0) }
    guard parts.count == 2, (1...4000).contains(parts[0]), (1...4000).contains(parts[1]) else { return nil }
    return CGSize(width: parts[0], height: parts[1])
}

let renderSettlingLimit = Duration.seconds(3)

@MainActor
func renderAfterTasksSettle(_ compiled: CompiledProgram, path: String, to imagePath: String, size: CGSize?) -> Int32 {
    guard let live = LiveProgram(compiled, hostFrame: size, capabilities: capabilityAccess) else {
        printError("\(path) has no struct ContentView: View, or it stopped while building")
        return 1
    }
    let settled = waitFor { await live.waitUntilIdle(limit: renderSettlingLimit) }
    print(live.session.takeOutput(), terminator: "")
    let image = live.image()
    let failure = live.session.failure
    _ = waitFor { await live.finish() }
    if let failure {
        printError("\(path):\(failure.line): trap: \(failure.message)")
        return 1
    }
    guard let image, FileManager.default.createFile(atPath: imagePath, contents: image) else {
        printError("no image for \(imagePath): the view is too large or the file cannot be written")
        return 1
    }
    if !settled {
        printError("note: \(path) still had tasks running after \(renderSettlingLimit), so \(imagePath) shows the frame at that moment")
    }
    return 0
}

@MainActor
func time(_ path: String, steps json: String) -> Int32 {
    guard let source = readSource(path) else { return 2 }
    guard let steps = try? JSONDecoder().decode([InteractionStep].self, from: Data(json.utf8)) else {
        printError("cannot read the steps \(json)")
        return 2
    }
    guard case .compiled(let compiled) = compileProgram(source: source) else {
        return check(path, policy: .none)
    }
    let failure = waitFor {
        await timeSteps(of: compiled, steps: steps) { print($0) }
    }
    guard let failure else { return 0 }
    printError("\(path): \(failure)")
    return 1
}

@MainActor
func show(_ path: String, seconds text: String) -> Int32 {
    guard let source = readSource(path) else { return 2 }
    guard let seconds = Int(text), (1...600).contains(seconds) else {
        printError("show takes a number of seconds from 1 to 600")
        return 2
    }
    guard case .compiled(let compiled) = compileProgram(source: source) else {
        return check(path, policy: .none)
    }
    guard let live = LiveProgram(compiled, capabilities: capabilityAccess) else {
        printError("\(path) has no struct ContentView: View, or it stopped while building")
        return 1
    }
    let before = processorTime()
    waitFor { try? await Task.sleep(for: .seconds(seconds)) }
    let used = processorTime() - before
    print(live.session.takeOutput(), terminator: "")
    let failure = live.session.failure
    _ = waitFor { await live.finish() }
    printError("processor time while shown: \(used.formatted(.number.precision(.fractionLength(1)))) ms over \(seconds) s")
    if let failure {
        printError("\(path):\(failure.line): trap: \(failure.message)")
        return 1
    }
    return 0
}

func processorTime() -> Double {
    var usage = rusage()
    getrusage(RUSAGE_SELF, &usage)
    let user = Double(usage.ru_utime.tv_sec) * 1000 + Double(usage.ru_utime.tv_usec) / 1000
    let system = Double(usage.ru_stime.tv_sec) * 1000 + Double(usage.ru_stime.tv_usec) / 1000
    return user + system
}

var allowedHosts: [String] = []
var includedPaths = LibraryInputs()
var swiftPackagePath: String?
var packageOutputPath: String?
var fixedLocation = ProcessInfo.processInfo.environment["PAPER_PLANE_LOCATION"].flatMap { $0.isEmpty ? nil : $0 }
var renderSize: CGSize?
var perfRepeats = 0
var targetPlatform = TargetPlatform.current
var benchEngineOnly = false
var manifestPath: String?
var arguments: [String] = []
var remaining = CommandLine.arguments[...]
while let next = remaining.popFirst() {
    if next == "--allow-host", let host = remaining.popFirst() {
        allowedHosts.append(host)
    } else if next == "--include" {
        guard let path = remaining.popFirst() else {
            printError("--include takes a .swift file or a directory of .swift files")
            exit(2)
        }
        includedPaths.files.append(path)
    } else if next == "--package" {
        guard let path = remaining.popFirst() else {
            printError("--package takes a .paperplane folder that paperplane add wrote")
            exit(2)
        }
        includedPaths.packages.append(path)
    } else if next == "--spm" {
        guard let path = remaining.popFirst() else {
            printError("--spm takes the folder of a Swift package")
            exit(2)
        }
        swiftPackagePath = path
    } else if next == "--output" {
        guard let path = remaining.popFirst() else {
            printError("--output takes the folder to write the .paperplane into")
            exit(2)
        }
        packageOutputPath = path
    } else if next == "--module" {
        guard let path = remaining.popFirst() else {
            printError("--module takes a directory of .swift files, compiled as a module named after the directory")
            exit(2)
        }
        includedPaths.modules.append(path)
    } else if next == "--location" {
        guard let fixture = remaining.popFirst(), FixedLocationProvider(demoCoordinate: fixture) != nil else {
            printError("--location takes a latitude and a longitude, as in 37.33,-122.01, optionally followed by an accuracy in meters and a time in seconds since 1970")
            exit(2)
        }
        fixedLocation = fixture
    } else if next == "--size" {
        guard let size = remaining.popFirst().flatMap(windowSize) else {
            printError("--size takes a width and a height, as in 900x600")
            exit(2)
        }
        renderSize = size
    } else if next == "--repeat" {
        guard let count = remaining.popFirst().flatMap({ Int($0) }), (0...10_000).contains(count) else {
            printError("--repeat takes a number of rounds from 0 to 10000")
            exit(2)
        }
        perfRepeats = count
    } else if next == "--platform" {
        guard let name = remaining.popFirst(), let platform = TargetPlatform(argument: name) else {
            printError("--platform takes ios or macos")
            exit(2)
        }
        targetPlatform = platform
    } else if next == "--manifest" {
        guard let path = remaining.popFirst() else {
            printError("--manifest takes the path of a host manifest")
            exit(2)
        }
        manifestPath = path
    } else if next == "--engine-only" {
        benchEngineOnly = true
    } else {
        arguments.append(next)
    }
}
let policy = allowedHosts.isEmpty ? NetworkPolicy.none : NetworkPolicy(allowedHosts: allowedHosts)
let toolLocationLimits: LocationLimits = {
    var limits = LocationLimits()
    limits.timeout = .seconds(3)
    return limits
}()
if let fixedLocation, FixedLocationProvider(demoCoordinate: fixedLocation) == nil {
    printError("PAPER_PLANE_LOCATION takes a latitude and a longitude, as in 37.33,-122.01, optionally followed by an accuracy in meters and a time in seconds since 1970, or denied, unavailable or pending; it is \(fixedLocation.debugDescription)")
    exit(2)
}
let hostFixture = ProcessInfo.processInfo.environment["PAPER_PLANE_HOST_ACCESS"].flatMap { $0.isEmpty ? nil : $0 } ?? "{}"
guard let fixedHostAccess = HostFixture(json: hostFixture)?.access() else {
    printError("PAPER_PLANE_HOST_ACCESS takes a JSON object with the fixtures of HostData and Host, as in {\"data\": \"{\\\"status\\\": \\\"open\\\"}\", \"host\": \"allow\"}")
    exit(2)
}
let capabilityAccess = CapabilityAccess(
    location: fixedLocation.flatMap(FixedLocationProvider.init(demoCoordinate:)).map { LocationAccess.granted($0, limits: toolLocationLimits) } ?? .none,
    hostData: fixedHostAccess.hostData,
    host: fixedHostAccess.host
)
if targetPlatform != .current, arguments.count < 2 || arguments[1] != "check" {
    printError("--platform works only with check, because only the platform the engine runs on can run a program")
    exit(2)
}
if manifestPath != nil, arguments.count < 2 || !["skill", "check"].contains(arguments[1]) {
    printError("--manifest belongs to paperplane skill and check")
    exit(2)
}
if arguments.count == 2, arguments[1] == "add" {
    guard let swiftPackagePath else {
        printError("usage: paperplane add --spm <package folder> [--output <folder>]")
        exit(2)
    }
    exit(addPackage(fromSwiftPackage: swiftPackagePath, output: packageOutputPath))
}
if swiftPackagePath != nil || packageOutputPath != nil {
    printError("--spm and --output belong to paperplane add")
    exit(2)
}
if arguments.count >= 2, arguments[1] == "skill" {
    guard arguments.count == 2 else {
        printError("usage: paperplane skill [--manifest file]")
        exit(2)
    }
    exit(printSkill(manifestPath: manifestPath))
}
if arguments.count == 5, arguments[1] == "compare-images", let rows = Int(arguments[4]) {
    exit(compareImages(arguments[2], arguments[3], ignoringTopRows: rows))
}
if arguments.count == 4, arguments[1] == "time" {
    exit(MainActor.assumeIsolated { time(arguments[2], steps: arguments[3]) })
}
if arguments.count == 4, arguments[1] == "perf" {
    exit(MainActor.assumeIsolated { perf(arguments[2], steps: arguments[3], repeats: perfRepeats) })
}
if arguments.count == 4, arguments[1] == "chains" {
    exit(MainActor.assumeIsolated { chainGrowth(count: Int(arguments[2]) ?? 2000, length: Int(arguments[3]).map { max(1, $0) }) })
}
if arguments.count == 5, arguments[1] == "steps" {
    exit(MainActor.assumeIsolated { steps(arguments[2], steps: arguments[3], into: arguments[4]) })
}
if arguments.count == 4, arguments[1] == "show" {
    exit(MainActor.assumeIsolated { show(arguments[2], seconds: arguments[3]) })
}
if arguments.count == 4 || (arguments.count == 5 && arguments[4] == "--live"), arguments[1] == "render" {
    exit(MainActor.assumeIsolated { render(arguments[2], includes: includedPaths, to: arguments[3], live: arguments.count == 5, size: renderSize) })
}
guard arguments.count == 3 else {
    printError("usage: paperplane add --spm <package folder> [--output <folder>], paperplane run|check|bench <file.swift> [--include path]... [--module directory]... [--package x.paperplane]... [--allow-host host]... [--location lat,lon], paperplane check <file.swift> [--include path]... --platform ios|macos [--manifest file], paperplane skill [--manifest file], paperplane render <file.swift> <image.png> [--include path]... [--live] [--size 900x600], paperplane time <file.swift> <steps.json>, paperplane steps <file.swift> <steps.json> <directory>, paperplane perf <file.swift> <steps.json> [--repeat N], paperplane show <file.swift> <seconds>, paperplane chains <count> [length], paperplane footprint <list.txt>, or paperplane compare-images <a.png> <b.png> <ignored top rows>")
    exit(2)
}

switch arguments[1] {
case "run":
    exit(run(arguments[2], includes: includedPaths, policy: policy))
case "check":
    var manifest: HostManifest?
    if manifestPath != nil {
        guard let declared = readManifest(manifestPath) else { exit(2) }
        manifest = declared
    }
    exit(check(arguments[2], includes: includedPaths, policy: policy, platform: targetPlatform, manifest: manifest))
case "bench":
    exit(benchmark(arguments[2], includes: includedPaths, engineOnly: benchEngineOnly))
case "footprint":
    exit(MainActor.assumeIsolated { programFootprint(listPath: arguments[2]) })
case "chains":
    exit(MainActor.assumeIsolated { chainGrowth(count: Int(arguments[2]) ?? 2000, length: nil) })
default:
    printError("unknown command \(arguments[1])")
    exit(2)
}
