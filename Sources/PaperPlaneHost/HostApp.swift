import PaperPlane
import Foundation
#if canImport(UIKit)
import IOSDriver
#endif
import SwiftUI

private let settlingLimit = Duration.seconds(3)

enum HostMode: String {
    case view
    case batch
    case bench
}

struct HostRequest {
    let mode: HostMode
    let program: URL
    let results: URL
    let packages: [URL]

    static func fromEnvironment() -> HostRequest? {
        let environment = ProcessInfo.processInfo.environment
        guard let mode = environment["PAPER_PLANE_MODE"].flatMap(HostMode.init(rawValue:)), let program = environment["PAPER_PLANE_PROGRAM"] else { return nil }
        let documents = URL(fileURLWithPath: NSHomeDirectory()).appending(path: "Documents")
        let results = documents.appending(path: environment["PAPER_PLANE_RESULTS"] ?? "results")
        let packages = (environment["PAPER_PLANE_PACKAGES"] ?? "")
            .split(separator: ":")
            .map { documents.appending(path: String($0)) }
        return HostRequest(mode: mode, program: documents.appending(path: program), results: results, packages: packages)
    }
}

@MainActor
final class ResultLog {
    private let directory: URL
    private var lines: [String] = []

    init(directory: URL) {
        self.directory = directory
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    }

    func record(_ line: String) {
        lines.append(line)
        print("paperplane-host: \(line)")
        write(lines.joined(separator: "\n") + "\n", to: "log.txt")
    }

    func write(_ text: String, to name: String) {
        try? Data(text.utf8).write(to: directory.appending(path: name), options: .atomic)
    }
}

func describe(_ diagnostics: [Diagnostic]) -> String {
    diagnostics.map { "\($0.line):\($0.column): \($0.code.rawValue): \($0.item)" + ($0.alternative.map { " (\($0))" } ?? "") }
        .joined(separator: "\n")
}

@MainActor
final class HostState: ObservableObject {
    @Published var model: ProgramModel?
    @Published var message = "Starting"
    private var session: ProgramSession?
    private var hasDrawnFirstFrame = false
    private let log: ResultLog?
    private let request: HostRequest?

    init() {
        request = HostRequest.fromEnvironment()
        log = request.map { ResultLog(directory: $0.results) }
    }

    func start() {
        guard let request, let log else {
            message = "Set PAPER_PLANE_MODE and PAPER_PLANE_PROGRAM"
            return
        }
        switch request.mode {
        case .view: showProgram(request, log: log)
        case .batch: runBatch(request, log: log)
        case .bench: runBenchmarks(request, log: log)
        }
    }

    private func showProgram(_ request: HostRequest, log: ResultLog) {
        guard let source = try? String(contentsOf: request.program, encoding: .utf8) else {
            finish(log, "cannot read \(request.program.path)")
            return
        }
        let packages: [DesignSystemPackage]
        do {
            packages = try request.packages.map { try DesignSystemPackage(contentsOf: $0) }
        } catch {
            finish(log, "cannot load package: \(error)")
            return
        }
        let compiledResult = packages.isEmpty
            ? compileProgram(source: source)
            : compileProgram(source: source, packages: packages)
        switch compiledResult {
        case .rejected(let diagnostics):
            log.write(describe(diagnostics), to: "diagnostics.txt")
            message = describe(diagnostics)
            finish(log, "rejected")
        case .compiled(let compiled):
            log.record("validated")
            let session = ProgramSession(compiled, lazyRows: .onDemand)
            if let limits = requestedLazyRowTurnLimits() {
                session.lazyRowTurnLimits = limits
            }
            guard let model = session.makeProgramModel() else {
                log.write(session.takeOutput(), to: "output.txt")
                finish(log, "failure: \(session.failure.map { "\($0.line):\($0.column): \($0.message)" } ?? "no root view")")
                return
            }
            self.session = session
            self.model = model
        }
    }

    func record(handedLink url: URL) {
        log?.record("link handed to the host: \(url.absoluteString)")
    }

    func firstFrameDrawn() {
        guard !hasDrawnFirstFrame, let log, let model, let session else { return }
        hasDrawnFirstFrame = true
        log.record("first frame drawn")
        #if canImport(UIKit)
        if let driver = IOSDriver.fromEnvironment(isBusy: { !model.isSettled }) {
            Task {
                await driver.run()
                log.write(session.takeOutput(), to: "output.txt")
                if let failure = model.failure {
                    log.record("failure: \(failure.line):\(failure.column): \(failure.message)")
                }
                finish(log, model.isSettled ? "settled" : "still running after the steps")
            }
            return
        }
        #endif
        Task {
            let deadline = ContinuousClock.now + settlingLimit
            while !model.isSettled, ContinuousClock.now < deadline {
                try? await Task.sleep(for: .milliseconds(20))
            }
            try? await Task.sleep(for: .milliseconds(300))
            log.write(session.takeOutput(), to: "output.txt")
            if let failure = model.failure {
                log.record("failure: \(failure.line):\(failure.column): \(failure.message)")
            }
            finish(log, model.isSettled ? "settled" : "still running after \(settlingLimit)")
        }
    }

    private func runBatch(_ request: HostRequest, log: ResultLog) {
        guard let listing = try? String(contentsOf: request.program, encoding: .utf8) else {
            finish(log, "cannot read \(request.program.path)")
            return
        }
        let directory = request.program.deletingLastPathComponent()
        let names = listing.split(separator: "\n").map(String.init)
        message = "Running \(names.count) programs"
        Task {
            for name in names {
                guard let source = try? String(contentsOf: directory.appending(path: name), encoding: .utf8) else {
                    log.write("unreadable\n", to: "\(name).status")
                    continue
                }
                let fixture = try? String(contentsOf: directory.appending(path: "\(name).location"), encoding: .utf8)
                let hostFixture = try? String(contentsOf: directory.appending(path: "\(name).host"), encoding: .utf8)
                let (output, status) = runToEnd(source, capabilities: capabilities(fixture: fixture, hostFixture: hostFixture))
                log.write(output, to: "\(name).out")
                log.write(status + "\n", to: "\(name).status")
                await Task.yield()
            }
            finish(log, "batch finished \(names.count)")
        }
    }

    private func capabilities(fixture: String?, hostFixture: String?) -> CapabilityAccess {
        if let access = hostFixture.flatMap(HostFixture.init(json:))?.access() { return access }
        guard let fixture, let provider = FixedLocationProvider(fixture: fixture.trimmingCharacters(in: .whitespacesAndNewlines)) else { return .none }
        return CapabilityAccess(location: .granted(provider))
    }

    private func runToEnd(_ source: String, capabilities: CapabilityAccess) -> (output: String, status: String) {
        if case .compiled(let compiled) = compileProgram(source: source), compiled.hasRootView {
            let session = ProgramSession(compiled, capabilities: capabilities)
            let output = session.takeOutput()
            let failure = session.failure
            _ = session.close()
            return (output, failure.map { "trap \($0.line):\($0.column): \($0.message)" } ?? "completed")
        }
        let result = runProgram(source: source, capabilities: capabilities)
        switch result.outcome {
        case .completed: return (result.output, "completed")
        case .trapped(let trap): return (result.output, "trap \(trap.line):\(trap.column): \(trap.reason)")
        case .rejected(let diagnostics): return (result.output, "rejected\n" + describe(diagnostics))
        }
    }

    private func runBenchmarks(_ request: HostRequest, log: ResultLog) {
        let names = (try? String(contentsOf: request.program, encoding: .utf8))?.split(separator: "\n").map(String.init) ?? []
        let directory = request.program.deletingLastPathComponent()
        message = "Measuring"
        Task {
            for name in names {
                guard let source = try? String(contentsOf: directory.appending(path: name), encoding: .utf8) else { continue }
                log.record(measure(name, source))
                await Task.yield()
            }
            finish(log, "bench finished")
        }
    }

    private func measure(_ name: String, _ source: String) -> String {
        var compiles: [Double] = []
        var compiled: CompiledProgram?
        for _ in 0..<20 {
            let (result, timings) = compileProgramTimed(source: source)
            compiles.append(milliseconds(timings.parse + timings.resolve + timings.emit))
            if case .compiled(let program) = result { compiled = program }
        }
        guard let compiled else { return "\(name): rejected" }
        var runs: [Double] = []
        for _ in 0..<5 {
            let start = ContinuousClock.now
            _ = execute(compiled)
            runs.append(milliseconds(start.duration(to: .now)))
        }
        return "\(name): compile median \(median(compiles)) ms, run median \(median(runs)) ms"
    }

    private func finish(_ log: ResultLog, _ line: String) {
        log.record(line)
        log.record("done")
    }
}

func milliseconds(_ duration: Duration) -> Double {
    let components = duration.components
    return Double(components.seconds) * 1000 + Double(components.attoseconds) / 1e15
}

func median(_ values: [Double]) -> Double {
    let sorted = values.sorted()
    return sorted.isEmpty ? 0 : sorted[sorted.count / 2]
}

struct HostView: View {
    @StateObject private var state = HostState()

    var body: some View {
        Group {
            if let model = state.model {
                ProgramView(model: model, openURL: { state.record(handedLink: $0) })
                    .onAppear {
                        DispatchQueue.main.async { state.firstFrameDrawn() }
                    }
            } else {
                Text(verbatim: state.message)
                    .padding()
            }
        }
        .onAppear { state.start() }
    }
}

@main
struct PaperPlaneHostApp: App {
    var body: some Scene {
        WindowGroup {
            HostView()
        }
    }
}

private func requestedLazyRowTurnLimits() -> LazyRowTurnLimits? {
    switch ProcessInfo.processInfo.environment["PAPER_PLANE_LAZY_ROW_TURNS"] {
    case "deferred":
        LazyRowTurnLimits(steps: LazyRowTurnLimits.standard.steps, buildTime: .zero, sizingTime: .zero)
    case "unbounded":
        LazyRowTurnLimits(steps: LazyRowTurnLimits.standard.steps, buildTime: .seconds(10), sizingTime: .seconds(10))
    default:
        nil
    }
}
