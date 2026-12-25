import AppKit
import BindingGenerator
import CryptoKit
import Engine
import EngineBytecode
import EngineHarness
@testable import EngineSwiftUI
import Foundation
import SwiftUI
import Testing
import ViewSnapshot

struct ConformanceProgram: Sendable, CustomTestStringConvertible {
    let relativePath: String
    let url: URL

    var testDescription: String { relativePath }

    func source() throws -> String {
        try String(contentsOf: url, encoding: .utf8)
    }
}

extension InteractionStep {
    var swiftLiteral: String {
        switch self {
        case .press(let index): ".press(\(index))"
        case .doubleClick(let index): ".doubleClick(\(index))"
        case .hold(let index, let seconds): ".hold(\(index), seconds: \(seconds))"
        case .submit(let index): ".submit(\(index))"
        case .toggle(let index, let value): ".toggle(\(index), to: \(value))"
        case .type(let index, let text): ".type(\(index), text: \(text.debugDescription))"
        case .scroll(let offset): ".scroll(to: \(offset))"
        case .rowAction(let row): ".rowAction(\(row))"
        }
    }
}

struct Interaction: Decodable, Sendable, CustomTestStringConvertible {
    let file: String
    let steps: [InteractionStep]
    let animated: Bool?

    init(file: String, steps: [InteractionStep], animated: Bool? = nil) {
        self.file = file
        self.steps = steps
        self.animated = animated
    }

    var testDescription: String { file }

    var animates: Bool { animated ?? false }

    var url: URL {
        ConformanceLayout.interactiveDirectory.appending(path: file)
    }

    static let all: [Interaction] = {
        let list = ConformanceLayout.interactiveDirectory.appending(path: "interactions.json")
        let every = (try? Data(contentsOf: list)).flatMap { try? JSONDecoder().decode([Interaction].self, from: $0) } ?? []
        return every.filter { ConformanceLayout.isSelected($0.file) }
    }()
}

struct RejectedExpectation: Decodable, Sendable, CustomTestStringConvertible {
    let file: String
    let code: String
    let line: Int
    let swiftcAccepts: Bool

    var testDescription: String { file }

    var url: URL {
        ConformanceLayout.rejectedDirectory.appending(path: file)
    }
}

enum ConformanceLayout {
    static let areas = [
        "literals", "arithmetic", "control-flow", "functions", "closures", "structs",
        "enums", "arrays", "optionals", "strings", "value-semantics", "uuid", "equality", "key-paths", "nested-types",
        "numbers", "ranges", "sets", "dictionaries", "dates", "errors", "async", "json", "network", "classes", "geometry", "extensions", "comparable", "protocols",
        "capabilities", "packages",
    ]

    static let repositoryRoot: URL = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .deletingLastPathComponent()

    static let conformanceRoot = repositoryRoot.appending(path: "Conformance")
    static let acceptedDirectory = conformanceRoot.appending(path: "Accepted")
    static let trappingDirectory = conformanceRoot.appending(path: "Trapping")
    static let rejectedDirectory = conformanceRoot.appending(path: "Rejected")
    static let renderedDirectory = conformanceRoot.appending(path: "Rendered")
    static let interactiveDirectory = conformanceRoot.appending(path: "Interactive")
    static let snapshotSource = repositoryRoot.appending(path: "Sources/ViewSnapshot/ViewSnapshot.swift")
    static let expectationsFile = rejectedDirectory.appending(path: "expectations.json")
    static let capabilityFixturesFile = conformanceRoot.appending(path: "capability-fixtures.json")
    static let capabilityStubDirectory = repositoryRoot.appending(path: "Sources/Capabilities")

    static let capabilityFixtures: [String: String] = {
        guard let data = try? Data(contentsOf: capabilityFixturesFile) else { return [:] }
        return (try? JSONDecoder().decode([String: String].self, from: data)) ?? [:]
    }()

    static let hostFixtures: [String: HostFixture] = {
        guard let data = try? Data(contentsOf: conformanceRoot.appending(path: "host-fixtures.json")) else { return [:] }
        return (try? JSONDecoder().decode([String: HostFixture].self, from: data)) ?? [:]
    }()

    static func capabilityFixture(for relativePath: String) -> ProgramCapabilityFixture {
        ProgramCapabilityFixture(location: capabilityFixtures[relativePath], host: hostFixtures[relativePath])
    }

    static let acceptedPrograms = programs(under: acceptedDirectory)
    static let trappingPrograms = programs(under: trappingDirectory)
    static let renderedPrograms = programs(under: renderedDirectory)
    static let rejectedExpectations: [RejectedExpectation] = ((try? loadRejectedExpectations()) ?? []).filter { isSelected("Rejected/\($0.file)") }

    static func loadRejectedExpectations() throws -> [RejectedExpectation] {
        let data = try Data(contentsOf: expectationsFile)
        return try JSONDecoder().decode([RejectedExpectation].self, from: data)
    }

    static func runsOnThisSystem(_ program: URL) -> Bool {
        let insideTheCorpus = program.pathComponents.drop { $0 != "Conformance" }
        guard let folder = insideTheCorpus.first(where: { $0.hasPrefix("System-") }) else { return true }
        let parts = folder.dropFirst("System-".count).split(separator: ".").compactMap { Int($0) }
        guard parts.count == 2 else { return true }
        let system = ProcessInfo.processInfo.operatingSystemVersion
        return (system.majorVersion, system.minorVersion) >= (parts[0], parts[1])
    }

    static let selection = ProcessInfo.processInfo.environment["PAPER_PLANE_ONLY"].map { $0.split(separator: ",").map(String.init) }

    static func isSelected(_ path: String) -> Bool {
        selection?.contains { path.contains($0) } ?? true
    }

    static func programs(under directory: URL) -> [ConformanceProgram] {
        let resolvedRoot = conformanceRoot.resolvingSymlinksInPath()
        let options: FileManager.DirectoryEnumerationOptions = [.skipsHiddenFiles]
        guard let enumerator = FileManager.default.enumerator(
            at: directory.resolvingSymlinksInPath(),
            includingPropertiesForKeys: nil,
            options: options
        ) else {
            return []
        }
        var found: [ConformanceProgram] = []
        while let next = enumerator.nextObject() {
            guard let url = next as? URL, url.pathExtension == "swift", runsOnThisSystem(url) else { continue }
            let resolved = url.resolvingSymlinksInPath()
            let relativePath = String(resolved.path.dropFirst(resolvedRoot.path.count + 1))
            guard isSelected(relativePath) else { continue }
            found.append(ConformanceProgram(relativePath: relativePath, url: resolved))
        }
        return found.sorted { $0.relativePath < $1.relativePath }
    }
}

actor AsyncSemaphore {
    private var available: Int
    private var waiters: [CheckedContinuation<Void, Never>] = []

    init(limit: Int) {
        available = limit
    }

    func acquire() async {
        if available > 0 {
            available -= 1
            return
        }
        await withCheckedContinuation { waiters.append($0) }
    }

    func release() {
        if waiters.isEmpty {
            available += 1
        } else {
            waiters.removeFirst().resume()
        }
    }

    nonisolated func withPermit<Result: Sendable>(
        _ body: @Sendable () async throws -> Result
    ) async throws -> Result {
        await acquire()
        do {
            let result = try await body()
            await release()
            return result
        } catch {
            await release()
            throw error
        }
    }
}

enum ProgramExit: Sendable, Equatable, CustomStringConvertible {
    case exited(Int32)
    case signaled(Int32)
    case timedOut

    var failedAtRuntime: Bool {
        switch self {
        case .exited(let status): status != 0
        case .signaled: true
        case .timedOut: false
        }
    }

    var description: String {
        switch self {
        case .exited(let status): "exit status \(status)"
        case .signaled(let signal): "signal \(signal)"
        case .timedOut: "timeout"
        }
    }
}

struct ProcessOutput: Sendable {
    let stdout: Data
    let stderr: Data
    let exit: ProgramExit

    var stderrText: String { String(decoding: stderr, as: UTF8.self) }
}

struct NativeRun: Sendable {
    let directory: URL
    let stdout: Data
    let exit: ProgramExit
}

struct ClockReading: Error, CustomStringConvertible {
    let spelling: String

    static let spellings = [
        "Date()", "Date.now", ".now", "timeIntervalSinceNow", "isDateInToday", "isDateInYesterday", "isDateInTomorrow", ".relative",
        "style:.timer", "style:.offset", "Date.init()", "Timer.publish",
    ]

    var description: String {
        "the program reads the clock through \(spelling), so its output changes from run to run and a cached swiftc result would be stale; use a fixed date, as in Date(timeIntervalSince1970: 1_700_000_000), and cover the clock with a live engine test"
    }

    static func refuse(_ source: String) throws {
        let compact = String(source.unicodeScalars.filter { !CharacterSet.whitespacesAndNewlines.contains($0) }.map(Character.init))
        if let spelling = spellings.first(where: { compact.contains($0) }) {
            throw ClockReading(spelling: spelling)
        }
    }
}

enum NativeRuns {
    private static let outputName = "stdout"
    private static let systemBuild: String = {
        let environment = [
            ProcessInfo.processInfo.operatingSystemVersionString, TimeZone.current.identifier, Locale.current.identifier,
        ].joined(separator: "\n")
        let digest = SHA256.hash(data: Data(environment.utf8))
        return digest.prefix(8).map { String(format: "%02x", $0) }.joined()
    }()

    static func result(of binary: URL, writing fileName: String?, environment: [String: String] = [:]) async throws -> NativeRun {
        let kept = URL(fileURLWithPath: binary.path + ".run-on-\(systemBuild)")
        if let stdout = try? Data(contentsOf: kept.appending(path: outputName)) {
            return NativeRun(directory: kept, stdout: stdout, exit: .exited(0))
        }
        let fresh = URL(fileURLWithPath: binary.path + ".run-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: fresh, withIntermediateDirectories: true)
        let target = fileName.map { fresh.appending(path: $0).path } ?? fresh.path
        let output = try await ProcessRunner.run(executable: binary, arguments: [target], environment: environment, timeout: 60)
        guard output.exit == .exited(0) else {
            try? FileManager.default.removeItem(at: fresh)
            return NativeRun(directory: fresh, stdout: output.stdout, exit: output.exit)
        }
        try output.stdout.write(to: fresh.appending(path: outputName))
        if (try? FileManager.default.moveItem(at: fresh, to: kept)) == nil {
            try? FileManager.default.removeItem(at: fresh)
        }
        return NativeRun(directory: kept, stdout: output.stdout, exit: output.exit)
    }
}

enum ProcessRunner {
    static func forgetStoredSettings(of executable: URL) {
        let source = executable.deletingLastPathComponent().appending(path: "main.swift")
        guard let text = try? String(contentsOf: source, encoding: .utf8), text.contains("@AppStorage(") else { return }
        let keys = Set(text.matches(of: /@AppStorage\("([^"]+)"\)/).map { String($0.output.1) })
        for key in keys {
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/usr/bin/defaults")
            process.arguments = ["delete", executable.lastPathComponent, key]
            process.standardOutput = FileHandle.nullDevice
            process.standardError = FileHandle.nullDevice
            try? process.run()
            process.waitUntilExit()
        }
    }

    static func run(
        executable: URL,
        arguments: [String],
        workingDirectory: URL? = nil,
        environment: [String: String] = [:],
        timeout: TimeInterval
    ) async throws -> ProcessOutput {
        try await withCheckedThrowingContinuation { continuation in
            Thread.detachNewThread {
                do {
                    let output = try runBlocking(
                        executable: executable,
                        arguments: arguments,
                        workingDirectory: workingDirectory,
                        environment: environment,
                        timeout: timeout
                    )
                    continuation.resume(returning: output)
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }

    static func runBlocking(
        executable: URL,
        arguments: [String],
        workingDirectory: URL? = nil,
        environment: [String: String] = [:],
        timeout: TimeInterval
    ) throws -> ProcessOutput {
        let fileManager = FileManager.default
        let captureDirectory = fileManager.temporaryDirectory.appending(path: "conformance-process-\(UUID().uuidString)")
        try fileManager.createDirectory(at: captureDirectory, withIntermediateDirectories: true)
        defer { try? fileManager.removeItem(at: captureDirectory) }
        let stdoutURL = captureDirectory.appending(path: "stdout")
        let stderrURL = captureDirectory.appending(path: "stderr")
        fileManager.createFile(atPath: stdoutURL.path, contents: nil)
        fileManager.createFile(atPath: stderrURL.path, contents: nil)
        let stdoutHandle = try FileHandle(forWritingTo: stdoutURL)
        let stderrHandle = try FileHandle(forWritingTo: stderrURL)
        defer {
            try? stdoutHandle.close()
            try? stderrHandle.close()
        }

        forgetStoredSettings(of: executable)
        let process = Process()
        process.executableURL = executable
        process.arguments = arguments
        process.currentDirectoryURL = workingDirectory
        if !environment.isEmpty {
            process.environment = ProcessInfo.processInfo.environment.merging(environment) { _, given in given }
        }
        process.standardInput = FileHandle.nullDevice
        process.standardOutput = stdoutHandle
        process.standardError = stderrHandle
        try process.run()

        let deadline = Date().addingTimeInterval(timeout)
        var timedOut = false
        while process.isRunning {
            if Date() > deadline {
                timedOut = true
                process.terminate()
                break
            }
            Thread.sleep(forTimeInterval: 0.005)
        }
        process.waitUntilExit()

        let exit: ProgramExit
        if timedOut {
            exit = .timedOut
        } else if process.terminationReason == .uncaughtSignal {
            exit = .signaled(process.terminationStatus)
        } else {
            exit = .exited(process.terminationStatus)
        }
        return ProcessOutput(
            stdout: try Data(contentsOf: stdoutURL),
            stderr: try Data(contentsOf: stderrURL),
            exit: exit
        )
    }
}

let capabilityModuleNameForSwiftc = "Capabilities"

struct ProgramCapabilityFixture {
    var location: String?
    var host: HostFixture?

    var cacheLabel: String? {
        guard let host else { return location }
        return "\(location ?? "denied"), host data \(host.data ?? "denied") and host \(host.host ?? "denied")"
    }
}

enum CapabilityStub {
    static let locationFixtureKey = "PAPER_PLANE_LOCATION_FIXTURE"
    static let hostDataFixtureKey = "PAPER_PLANE_HOST_DATA_FIXTURE"
    static let hostFixtureKey = "PAPER_PLANE_HOST_FIXTURE"

    static func isImported(by source: String) -> Bool {
        source.range(of: #"(?m)^import \#(capabilityModuleNameForSwiftc)\s*$"#, options: .regularExpression) != nil
    }

    static let sourceFiles: [URL] = {
        let files = (try? FileManager.default.contentsOfDirectory(at: ConformanceLayout.capabilityStubDirectory, includingPropertiesForKeys: nil)) ?? []
        return files.filter { $0.pathExtension == "swift" }.sorted { $0.lastPathComponent < $1.lastPathComponent }
    }()

    static let sourceDigest: String = {
        let joined = sourceFiles.map { (try? String(contentsOf: $0, encoding: .utf8)) ?? "" }.joined(separator: "\n")
        return SHA256.hash(data: Data(joined.utf8)).map { String(format: "%02x", $0) }.joined()
    }()

    private static let builder = StubBuilder()

    static func libraryDirectory() async throws -> URL {
        try await builder.directory()
    }

    static func environment(fixture: ProgramCapabilityFixture) -> [String: String] {
        [
            locationFixtureKey: fixture.location ?? "denied",
            hostDataFixtureKey: fixture.host?.data ?? "denied",
            hostFixtureKey: fixture.host?.host ?? "denied",
        ]
    }

    static func access(fixture: ProgramCapabilityFixture) -> CapabilityAccess {
        guard var access = (fixture.host ?? HostFixture()).access() else {
            Issue.record("malformed fixture in Conformance/host-fixtures.json: \(String(describing: fixture.host))")
            return .none
        }
        guard let location = fixture.location else { return access }
        guard let provider = FixedLocationProvider(fixture: location) else {
            Issue.record("malformed location fixture \(location.debugDescription) in Conformance/capability-fixtures.json")
            return .none
        }
        access.location = .granted(provider)
        return access
    }
}

@Test func everyCapabilityFixtureIsWellFormedAndNamesAProgram() {
    #expect(!ConformanceLayout.capabilityFixtures.isEmpty)
    for (path, fixture) in ConformanceLayout.capabilityFixtures {
        #expect(FixedLocationProvider(fixture: fixture) != nil, "\(path): \(fixture.debugDescription)")
        #expect(FileManager.default.fileExists(atPath: ConformanceLayout.conformanceRoot.appending(path: path).path), "\(path) does not exist")
    }
    #expect(!ConformanceLayout.hostFixtures.isEmpty)
    for (path, fixture) in ConformanceLayout.hostFixtures {
        #expect(fixture.access() != nil, "\(path)")
        #expect(FileManager.default.fileExists(atPath: ConformanceLayout.conformanceRoot.appending(path: path).path), "\(path) does not exist")
    }
}

actor StubBuilder {
    private var built: URL?

    func directory() async throws -> URL {
        if let built { return built }
        let directory = NativeCompiler.cacheRoot.appending(path: "capabilities-\(CapabilityStub.sourceDigest.prefix(16))")
        let library = directory.appending(path: "lib\(capabilityModuleNameForSwiftc).a")
        if !FileManager.default.fileExists(atPath: library.path) {
            try await build(into: directory)
        }
        built = directory
        return directory
    }

    private func build(into directory: URL) async throws {
        let fileManager = FileManager.default
        try fileManager.createDirectory(at: NativeCompiler.cacheRoot, withIntermediateDirectories: true)
        let staging = NativeCompiler.cacheRoot.appending(path: ".staging-\(UUID().uuidString)")
        try fileManager.createDirectory(at: staging, withIntermediateDirectories: true)
        defer { try? fileManager.removeItem(at: staging) }
        let module = capabilityModuleNameForSwiftc
        let output = try await ProcessRunner.run(
            executable: NativeCompiler.swiftcExecutable,
            arguments: ["swiftc", "-swift-version", "6", "-parse-as-library", "-module-name", module, "-emit-library", "-static",
                        "-emit-module", "-emit-module-path", "\(module).swiftmodule"] + CapabilityStub.sourceFiles.map(\.path) + ["-o", "lib\(module).a"],
            workingDirectory: staging,
            timeout: 300
        )
        guard output.exit == .exited(0) else { throw NativeCompilationFailure(diagnostics: output.stderrText) }
        if (try? fileManager.moveItem(at: staging, to: directory)) == nil, !fileManager.fileExists(atPath: directory.path) {
            throw NativeCompilationFailure(diagnostics: "could not keep the Capabilities stub in \(directory.path)")
        }
    }
}

struct NativeCompilationFailure: Error, CustomStringConvertible {
    let diagnostics: String

    var description: String { "swiftc failed to build the program:\n\(diagnostics)" }
}

enum NativeCompiler {
    static let trappingPrelude = "@preconcurrency import Darwin\nsetvbuf(stdout, nil, _IONBF, 0)\n"

    static let cacheRoot = ConformanceLayout.repositoryRoot
        .appending(path: ".build")
        .appending(path: "conformance-cache")

    static let swiftcExecutable = URL(fileURLWithPath: "/usr/bin/xcrun")

    static let compilerVersion: String = {
        let output = try? ProcessRunner.runBlocking(
            executable: swiftcExecutable,
            arguments: ["swiftc", "--version"],
            timeout: 60
        )
        return output.map { String(decoding: $0.stdout, as: UTF8.self) + $0.stderrText } ?? "unknown-compiler"
    }()

    static let semaphore = AsyncSemaphore(
        limit: max(2, min(ProcessInfo.processInfo.activeProcessorCount, 8))
    )

    static func compiledProgram(source: String, trapping: Bool) async throws -> URL {
        let flavor = trapping ? "trapping" : "plain"
        let compiledSource = trapping ? trappingPrelude + source : source
        let directory = cacheDirectory(flavor: flavor, source: compiledSource)
        let binary = directory.appending(path: "program")
        if FileManager.default.fileExists(atPath: binary.path) {
            return binary
        }
        try await semaphore.withPermit {
            try await build(source: compiledSource, into: directory, emittingSIL: false)
        }
        return binary
    }

    static let snapshotDriver = "\n_ = writeSnapshot(of: ContentView(), toPath: CommandLine.arguments[1])\n"

    static func compiledRenderer(source: String) async throws -> URL {
        let snapshotSource = try String(contentsOf: ConformanceLayout.snapshotSource, encoding: .utf8)
        let compiledSource = source + snapshotDriver
        let directory = cacheDirectory(flavor: "rendered", source: snapshotSource + compiledSource)
        let binary = directory.appending(path: "program")
        if FileManager.default.fileExists(atPath: binary.path) {
            return binary
        }
        try await semaphore.withPermit {
            try await build(
                source: compiledSource,
                into: directory,
                emittingSIL: false,
                supportFiles: [ConformanceLayout.snapshotSource]
            )
        }
        return binary
    }

    static func interactiveDriver(steps: [InteractionStep], animates: Bool) -> String {
        recordingControls(steps: steps) + """
        exit(writeInteractiveSnapshots(of: ContentView(), steps: steps, \(animates ? "animates: true, " : "")toDirectory: CommandLine.arguments[1]) ? 0 : 1)
        """
    }

    static func timingDriver(steps: [InteractionStep]) -> String {
        recordingControls(steps: steps) + """
        exit(await writeInteractionTimings(of: ContentView(), steps: steps) ? 0 : 1)
        """
    }

    private static func recordingControls(steps: [InteractionStep]) -> String {
        let literal = "[" + steps.map(\.swiftLiteral).joined(separator: ", ") + "]"
        return """

        typealias Button<Label: View> = RecordingButton<Label>
        typealias Toggle<Label: View> = RecordingToggle<Label>
        typealias TextField<Label: View> = RecordingTextField<Label>
        let steps: [InteractionStep] = \(literal)

        """
    }

    static func compiledInteractive(source: String, steps: [InteractionStep], animates: Bool = false, fixture: String? = nil) async throws -> URL {
        let links = source.contains("NavigationLink") ? recordingLinks : ""
        let flavor = fixture.map { "interactive with location \($0)" } ?? "interactive"
        return try await compiledWithSnapshots(source: withRecordingGestures(source) + links + interactiveDriver(steps: steps, animates: animates), flavor: flavor)
    }

    private static let recordingLinks = """

    typealias NavigationLink<Label: View, Destination: View> = RecordingNavigationLink<Label, Destination>

    """

    static func compiledTimed(source: String, steps: [InteractionStep]) async throws -> URL {
        try await compiledWithSnapshots(source: withRecordingGestures(source) + timingDriver(steps: steps), flavor: "timed")
    }

    private static func compiledWithSnapshots(source compiledSource: String, flavor: String) async throws -> URL {
        let snapshotSource = try String(contentsOf: ConformanceLayout.snapshotSource, encoding: .utf8)
        let directory = cacheDirectory(flavor: flavor, source: snapshotSource + compiledSource)
        let binary = directory.appending(path: "program")
        if FileManager.default.fileExists(atPath: binary.path) {
            return binary
        }
        try await semaphore.withPermit {
            try await build(
                source: compiledSource,
                into: directory,
                emittingSIL: false,
                supportFiles: [ConformanceLayout.snapshotSource]
            )
        }
        return binary
    }

    static func swiftcAccepts(source: String) async throws -> Bool {
        let directory = cacheDirectory(flavor: "verdict", source: source)
        let verdict = directory.appending(path: "verdict")
        if let cached = try? String(contentsOf: verdict, encoding: .utf8) {
            return cached == "accepted"
        }
        try await semaphore.withPermit {
            try await build(source: source, into: directory, emittingSIL: true)
        }
        return try String(contentsOf: verdict, encoding: .utf8) == "accepted"
    }

    static let compilerArguments = ["-swift-version", "6", "-module-name", programModuleName]

    private static func cacheDirectory(flavor: String, source: String) -> URL {
        let stub = CapabilityStub.isImported(by: source) ? "\n\(CapabilityStub.sourceDigest)" : ""
        let packages = PackageFixtures.cacheKey(for: source)
        let digest = SHA256.hash(data: Data("\(compilerVersion)\n\(compilerArguments.joined(separator: " "))\n\(flavor)\n\(source)\(stub)\(packages)".utf8))
        let key = digest.map { String(format: "%02x", $0) }.joined()
        return cacheRoot.appending(path: key)
    }

    private static func build(
        source: String,
        into directory: URL,
        emittingSIL: Bool,
        supportFiles: [URL] = []
    ) async throws {
        let fileManager = FileManager.default
        try fileManager.createDirectory(at: cacheRoot, withIntermediateDirectories: true)
        let staging = cacheRoot.appending(path: ".staging-\(UUID().uuidString)")
        try fileManager.createDirectory(at: staging, withIntermediateDirectories: true)
        defer { try? fileManager.removeItem(at: staging) }

        try source.write(to: staging.appending(path: "main.swift"), atomically: true, encoding: .utf8)
        let outputName = emittingSIL ? "program.sil" : "program"
        var arguments = ["swiftc"] + compilerArguments
        if emittingSIL {
            arguments.append("-emit-sil")
        }
        if CapabilityStub.isImported(by: source) {
            let stub = try await CapabilityStub.libraryDirectory()
            arguments += ["-I", stub.path, "-L", stub.path, "-l\(capabilityModuleNameForSwiftc)"]
        }
        let packages = try await PackageFixtures.swiftcInputs(for: source)
        arguments += packages.arguments
        for bundle in packages.bundles {
            try fileManager.copyItem(at: bundle, to: staging.appending(path: bundle.lastPathComponent))
        }
        arguments += ["main.swift"] + supportFiles.map(\.path) + ["-o", outputName]
        let output = try await ProcessRunner.run(
            executable: swiftcExecutable,
            arguments: arguments,
            workingDirectory: staging,
            timeout: 300
        )
        let succeeded = output.exit == .exited(0)
        if emittingSIL {
            try (succeeded ? "accepted" : "rejected").write(
                to: staging.appending(path: "verdict"),
                atomically: true,
                encoding: .utf8
            )
        } else if !succeeded {
            throw NativeCompilationFailure(diagnostics: output.stderrText)
        }
        publish(staging: staging, as: directory)
    }

    private static func publish(staging: URL, as directory: URL) {
        let fileManager = FileManager.default
        if fileManager.fileExists(atPath: directory.path) {
            return
        }
        try? fileManager.moveItem(at: staging, to: directory)
    }
}

extension RunOutcome {
    var trap: RuntimeTrap? {
        if case .trapped(let trap) = self { return trap }
        return nil
    }

    var diagnostics: [Diagnostic]? {
        if case .rejected(let diagnostics) = self { return diagnostics }
        return nil
    }

    var isCompleted: Bool {
        if case .completed = self { return true }
        return false
    }

    var summary: String {
        switch self {
        case .completed:
            return "completed"
        case .trapped(let trap):
            return "trapped at line \(trap.line): \(trap.reason)"
        case .rejected(let diagnostics):
            return "rejected: " + diagnostics.map(\.summary).joined(separator: "; ")
        }
    }
}

extension Diagnostic {
    var summary: String {
        let alternativeText = alternative.map { " (alternative: \($0))" } ?? ""
        return "\(code.rawValue) at \(line):\(column) on '\(item)'\(alternativeText)"
    }
}

enum OutputComparison {
    static func difference(native: Data, engine: Data) -> String {
        let nativeLines = lines(of: native)
        let engineLines = lines(of: engine)
        let endMarker = "<end of output>"
        for index in 0..<max(nativeLines.count, engineLines.count) {
            let nativeLine = index < nativeLines.count ? nativeLines[index] : endMarker
            let engineLine = index < engineLines.count ? engineLines[index] : endMarker
            if nativeLine != engineLine {
                return "first difference at output line \(index + 1): swiftc printed \(nativeLine.debugDescription), engine printed \(engineLine.debugDescription)"
            }
        }
        return "outputs differ only in bytes that do not change line splitting"
    }

    private static func lines(of data: Data) -> [String] {
        String(decoding: data, as: UTF8.self)
            .split(separator: "\n", omittingEmptySubsequences: false)
            .map(String.init)
    }
}

@Suite("Conformance catalog")
struct ConformanceCatalogTests {
    @Test("every area has accepted programs")
    func everyAreaHasAcceptedPrograms() {
        for area in ConformanceLayout.areas {
            let prefix = "Accepted/\(area)/"
            let count = ConformanceLayout.acceptedPrograms.filter { $0.relativePath.hasPrefix(prefix) }.count
            #expect(count > 0, "no accepted programs under \(prefix)")
        }
    }

    @Test("accepted programs live only in known areas")
    func acceptedProgramsLiveInKnownAreas() {
        for program in ConformanceLayout.acceptedPrograms {
            let area = program.relativePath.split(separator: "/").dropFirst().first.map(String.init)
            #expect(area.map(ConformanceLayout.areas.contains) == true, "\(program.relativePath) is outside the known areas")
        }
    }

    @Test("interactive programs and interactions.json match one to one")
    func interactionsMatchPrograms() throws {
        let list = ConformanceLayout.interactiveDirectory.appending(path: "interactions.json")
        let listed = try JSONDecoder().decode([Interaction].self, from: Data(contentsOf: list)).map(\.file)
        let onDisk = ConformanceLayout.programs(under: ConformanceLayout.interactiveDirectory).map(\.relativePath)
            .map { String($0.dropFirst("Interactive/".count)) }
        #expect(!listed.isEmpty)
        #expect(Set(listed) == Set(onDisk))
    }

    @Test("interactive screen copies match their benchmarks", arguments: [
        ("screen-dashboard.swift", "ui-dashboard.swift"),
        ("screen-settings-form.swift", "ui-settings-form.swift"),
    ])
    func interactiveScreenCopiesMatchTheirBenchmarks(copy: String, benchmark: String) throws {
        let copied = try Data(contentsOf: ConformanceLayout.interactiveDirectory.appending(path: copy))
        let original = try Data(contentsOf: ConformanceLayout.repositoryRoot.appending(path: "Benchmarks/\(benchmark)"))
        #expect(copied == original)
    }

    @Test("rendered programs exist")
    func renderedProgramsExist() {
        #expect(!ConformanceLayout.renderedPrograms.isEmpty)
    }

    @Test("trapping programs exist")
    func trappingProgramsExist() {
        #expect(!ConformanceLayout.trappingPrograms.isEmpty)
    }

    @Test("rejected expectations parse and use allowed codes")
    func rejectedExpectationsParse() throws {
        let expectations = try ConformanceLayout.loadRejectedExpectations()
        #expect(!expectations.isEmpty)
        for expectation in expectations {
            #expect(DiagnosticCode(rawValue: expectation.code) != nil, "\(expectation.file) uses unknown code \(expectation.code)")
            #expect(expectation.line >= 1, "\(expectation.file) has line \(expectation.line)")
        }
    }

    @Test("rejected expectations and rejected programs match one to one")
    func rejectedExpectationsMatchPrograms() throws {
        let expectations = try ConformanceLayout.loadRejectedExpectations()
        let listed = expectations.map(\.file)
        #expect(Set(listed).count == listed.count, "expectations.json lists a file twice")
        let onDisk = ConformanceLayout.programs(under: ConformanceLayout.rejectedDirectory).map(\.relativePath)
            .map { String($0.dropFirst("Rejected/".count)) }
        #expect(Set(listed) == Set(onDisk), "expectations.json and Conformance/Rejected disagree")
    }
}

private let busyStepSpinCeiling = 40_000_000

@MainActor
private func pressTime(of source: String) async -> Duration? {
    guard case .compiled(let compiled) = compileProgram(source: source), let live = LiveProgram(compiled) else { return nil }
    let timing = await live.measure(.press(0), limit: .seconds(60))
    _ = await live.finish()
    return timing?.total
}

@Test("Accepted program matches swiftc", arguments: ConformanceLayout.acceptedPrograms)
func acceptedProgramMatchesSwiftc(program: ConformanceProgram) async throws {
    let source = try program.source()
    let fixture = ConformanceLayout.capabilityFixture(for: program.relativePath)
    let binary = try await NativeCompiler.compiledProgram(source: source, trapping: false)
    let native = try await ProcessRunner.run(executable: binary, arguments: [], environment: CapabilityStub.environment(fixture: fixture), timeout: 60)
    #expect(native.exit == .exited(0), "swiftc build ended with \(native.exit)")

    let engine = try PackageFixtures.run(source: source, capabilities: CapabilityStub.access(fixture: fixture))
    #expect(engine.outcome.isCompleted, "engine outcome was \(engine.outcome.summary)")
    let outputsMatch = Data(engine.output.utf8) == native.stdout
    #expect(
        outputsMatch,
        "\(OutputComparison.difference(native: native.stdout, engine: Data(engine.output.utf8)))"
    )
}

func showsInk(_ image: Data) -> Bool {
    guard let bitmap = NSBitmapImageRep(data: image) else { return false }
    for y in 0..<bitmap.pixelsHigh {
        for x in 0..<bitmap.pixelsWide {
            if let color = bitmap.colorAt(x: x, y: y)?.usingColorSpace(.sRGB),
               color.brightnessComponent < 0.9 || color.saturationComponent > 0.2 {
                return true
            }
        }
    }
    return false
}

private let frameworkLogPrefixes = ["Charts: "]

func withoutFrameworkLogs(_ output: Data) -> Data {
    let text = String(decoding: output, as: UTF8.self)
    var lines = text.components(separatedBy: "\n")
    lines.removeAll { line in frameworkLogPrefixes.contains { line.hasPrefix($0) } }
    return Data(lines.joined(separator: "\n").utf8)
}

@Test("Framework log lines are dropped from swiftc output and nothing else is")
func frameworkLogLinesAreDropped() {
    let output = Data("a\nCharts: Custom UnitPoint values are not supported\nb\n Charts: kept\n".utf8)
    #expect(withoutFrameworkLogs(output) == Data("a\nb\n Charts: kept\n".utf8))
    #expect(withoutFrameworkLogs(Data("x\n".utf8)) == Data("x\n".utf8))
}

@Test("Programs that read the clock are refused where a cached result would be compared")
func programsThatReadTheClockAreRefused() {
    #expect(throws: ClockReading.self) { try ClockReading.refuse("let now = Date()") }
    #expect(throws: ClockReading.self) { try ClockReading.refuse("Text(start, style: .timer)") }
    #expect(throws: ClockReading.self) { try ClockReading.refuse("Entry(date: .now)") }
    #expect(throws: ClockReading.self) { try ClockReading.refuse("let now = Date( )") }
    #expect(throws: ClockReading.self) { try ClockReading.refuse("Text(start, style:.timer)") }
    #expect(throws: ClockReading.self) { try ClockReading.refuse("Text(start, style :\n .offset)") }
    #expect(throws: ClockReading.self) { try ClockReading.refuse("let now = Date.init()") }
    #expect(throws: ClockReading.self) { try ClockReading.refuse("let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()") }
    #expect(throws: Never.self) { try ClockReading.refuse("let start = Date(timeIntervalSince1970: 1_700_000_000)") }
}

@MainActor
@Test("Rendered program matches swiftc pixel for pixel", arguments: ConformanceLayout.renderedPrograms)
func renderedProgramMatchesSwiftc(program: ConformanceProgram) async throws {
    try await checkRenderedProgram(program, shape: .processDefault)
}

let erasedShapeRenderedPrograms = ConformanceLayout.renderedPrograms.filter { program in
    ["Rendered/stacks-of-ten-eleven-and-twelve-children.swift", "Rendered/button-styles.swift", "Rendered/Lists/section-header-and-footer-views.swift",
     "Rendered/chart-bars-with-a-rule.swift", "Rendered/accessibility-modifiers-leave-the-drawing-alone.swift", "Rendered/binding-get-set-through-controls.swift"]
        .contains { program.relativePath.hasSuffix($0) }
}

let erasedShapeInteractions = Interaction.all.filter {
    ["counter.swift", "foreach-rows-keep-their-state.swift", "if-toggled-by-state.swift", "picker-selection-follows-state.swift",
     "transitions-insert-and-remove-views.swift", "state-in-stacks-of-ten-and-eleven-children.swift"].contains($0.file)
}

@Test("The erased-shape subsets keep all six programs each, so a renamed file cannot shrink them")
func erasedShapeSubsetsKeepTheirPrograms() {
    guard ProcessInfo.processInfo.environment["PAPER_PLANE_ONLY"] == nil else { return }
    #expect(erasedShapeRenderedPrograms.count == 6)
    #expect(erasedShapeInteractions.count == 6)
}

@MainActor
@Test("A handful of rendered programs also match swiftc in the erased bridge shape", arguments: erasedShapeRenderedPrograms)
func renderedProgramMatchesSwiftcErased(program: ConformanceProgram) async throws {
    try await checkRenderedProgram(program, shape: .erased)
}

@MainActor
@Test("A handful of rendered programs also match swiftc in the round 46 typed slot shape", arguments: erasedShapeRenderedPrograms)
func renderedProgramMatchesSwiftcInTypedSlots(program: ConformanceProgram) async throws {
    try await checkRenderedProgram(program, shape: .typed)
}

@MainActor
func checkRenderedProgram(_ program: ConformanceProgram, shape: BridgeShape, compiledByEngine: CompileResult? = nil) async throws {
    let source = try program.source()
    try ClockReading.refuse(source)
    let binary = try await NativeCompiler.compiledRenderer(source: source)
    let native = try await NativeRuns.result(of: binary, writing: "image.png")
    #expect(native.exit == .exited(0), "swiftc build ended with \(native.exit)")
    let nativeImage = try Data(contentsOf: native.directory.appending(path: "image.png"))

    guard case .compiled(let compiled) = try compiledByEngine ?? PackageFixtures.compile(source: source) else {
        Issue.record("engine rejected the program: \(try PackageFixtures.run(source: source).outcome.summary)")
        return
    }
    let (result, drawn) = evaluateRootView(compiled) { _, session -> (image: Data?, shapeFailure: RuntimeTrap?, settled: Bool, layoutStop: TrapReason?) in
        let drawShape: @MainActor (Int, Int, CGRect) -> [Double] = { session.shapePath(action: $0, fingerprint: $1, in: $2) }
        let drawCanvas: @MainActor (Int, Int, CGSize) -> CanvasDrawing = { session.canvasDrawing(action: $0, fingerprint: $1, size: $2) }
        let settled = drawSettled(session) { view, report, stop in
            snapshotPNG(of: InterpretedView(node: view, showsNavigationBars: false, bridgeShape: shape, drawShape: drawShape, drawCanvas: drawCanvas, reportGeometry: report, recordLayoutStop: stop, lazyRows: session.lazyRowHandlers, packageResources: session.packageResources))
        }
        return (settled?.drawn, session.shapeFailure, settled?.isSettled ?? false, settled?.layoutStop)
    }
    let nativeOutput = withoutFrameworkLogs(native.stdout)
    #expect(Data(result.output.utf8) == nativeOutput, "\(OutputComparison.difference(native: nativeOutput, engine: Data(result.output.utf8)))")
    guard case .rendered = result.outcome else {
        Issue.record("engine did not produce a view")
        return
    }
    #expect(result.leftover == LeakReport(liveObjects: 0, liveBytes: 0))
    #expect(drawn.shapeFailure == nil, "a shape failed to draw: \(drawn.shapeFailure?.reason ?? "")")
    #expect(drawn.settled, "GeometryReader sizes did not settle within \(maximumSettlingDraws) draws")
    #expect(drawn.layoutStop == nil, "the program stopped while laying out: \(drawn.layoutStop?.message ?? "")")
    let engineImage = try #require(drawn.image)
    #expect(!nativeImage.isEmpty)
    #expect(program.relativePath.hasSuffix("vstack-empty.swift") || showsInk(nativeImage), "the swiftc image is blank")
    expectTypedChainCountUnderTheTestLimit()
    #expect(engineImage == nativeImage, "images differ: swiftc \(nativeImage.count) bytes, engine \(engineImage.count) bytes, saved in \(savedMismatch(program, native: nativeImage, engine: engineImage))")
}

private func savedMismatch(_ program: ConformanceProgram, native: Data, engine: Data) -> String {
    guard native != engine else { return "" }
    let folder = ConformanceLayout.repositoryRoot.appending(path: ".build/rendered-failures")
    let name = program.relativePath.replacingOccurrences(of: "/", with: "-").replacingOccurrences(of: ".swift", with: "")
    try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    try? native.write(to: folder.appending(path: "\(name)-swiftc.png"))
    try? engine.write(to: folder.appending(path: "\(name)-engine.png"))
    return folder.path
}

enum AnimatedRows {
    static func differing(_ sample: Data?, from settled: Data?) -> [Int]? {
        guard let sample, let settled, let first = NSBitmapImageRep(data: sample), let second = NSBitmapImageRep(data: settled),
              first.pixelsWide == second.pixelsWide, first.pixelsHigh == second.pixelsHigh,
              let firstBytes = first.bitmapData, let secondBytes = second.bitmapData,
              first.bytesPerRow == second.bytesPerRow else { return nil }
        let rowBytes = first.bytesPerRow
        return (0..<first.pixelsHigh).filter { row in
            memcmp(firstBytes + row * rowBytes, secondBytes + row * rowBytes, rowBytes) != 0
        }
    }

    static func describe(_ rows: [Int]?) -> String {
        guard let rows else { return "(no image)" }
        var runs: [String] = []
        var start: Int?
        var previous = -2
        for row in rows + [Int.min] {
            if row != previous + 1 {
                if let start { runs.append(start == previous ? "\(start)" : "\(start)-\(previous)") }
                start = row
            }
            previous = row
        }
        return runs.isEmpty ? "none" : runs.joined(separator: ", ")
    }
}

private func savedInteractiveMismatch(_ file: String, step: Int, native: Data?, engine: Data?) -> String {
    guard let native, let engine, native != engine else { return "" }
    let folder = ConformanceLayout.repositoryRoot.appending(path: ".build/rendered-failures")
    let name = "Interactive-" + file.replacingOccurrences(of: ".swift", with: "") + "-\(step)"
    try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    try? native.write(to: folder.appending(path: "\(name)-swiftc.png"))
    try? engine.write(to: folder.appending(path: "\(name)-engine.png"))
    return folder.path
}

private let maximumSweepDraws = 15000
private let drawsPerValue = 1
private let drawsPerNumberStyle = 3

private func sampledValues(_ names: [String]) -> [ViewArgument] {
    let last = max(names.count - 1, 0)
    return Array(Set([0, last / 2, last])).sorted().map { .int($0) }
}

private func optionSets(of names: [String]) -> [ViewArgument] {
    let members = names.indices.map { ViewNode(api: -11, arguments: [.int($0)]) }
    return [.view(ViewNode(api: -14, arguments: [.views([])])), .view(ViewNode(api: -14, arguments: [.views(members)]))]
}

private func nested(_ name: String, _ depth: Int) -> String {
    String(repeating: "\(name) { ", count: depth) + "Text(\"deep\")" + String(repeating: " }", count: depth)
}

private let extremeDrawLimit = Duration.seconds(3)
private let maximumNavigationNesting = 12

private let extremeViewsSinceSystem27_1: [String] = [
    String(repeating: "ArrangementView { ", count: 45) + "Text(\"deep\")" + String(repeating: " } secondary: { Text(\"s\") }", count: 45),
]

private let hasSystem27_1: Bool = {
    let system = ProcessInfo.processInfo.operatingSystemVersion
    return (system.majorVersion, system.minorVersion) >= (27, 1)
}()

private let extremeFormattedTitles: [String] = [0, 998, 999, 1000, 10_000].map { length in
    [
        "Text(\"A \\(1.5, format: .number.precision(.fractionLength(\(length))))\")",
        "Button(\"B \\(7, format: .percent.precision(.significantDigits(\(length))))\") { }",
        "Label(\"C \\(-2.5, format: .currency(code: \"USD\").precision(.fractionLength(\(length))).sign(strategy: .always()))\", systemImage: \"star\")",
        "Toggle(\"D \\(1e9, format: .number.notation(.scientific).precision(.significantDigits(\(length))).grouping(.never))\", isOn: $on)",
        "Text(\"E \\(Int.min, format: .number.precision(.fractionLength(0...\(length))))\")",
        "Text(\"F \\(1.5, format: .number.precision(.significantDigits(\(length)..<Int.max)))\")",
    ].joined(separator: "; ")
}.map { "VStack { \($0) }" } + ["1e12", "-1e12"].map { seconds in
    let date = "Date(timeIntervalSinceReferenceDate: \(seconds))"
    return [
        "Text(\"T \\(\(date), style: .timer)\")",
        "Text(\"R \\(\(date), style: .relative)\")",
        "Text(\"O \\(\(date), style: .offset)\")",
        "Button(\"D \\(\(date), style: .date) \\(\(date), style: .time)\") { }",
        "Text(\"F \\(\(date), format: .dateTime.era(.wide).year().quarter(.wide).month(.wide).week().day().weekday(.wide).hour().minute(.twoDigits).second(.twoDigits))\")",
        "Text(\"G \\(\(date), format: .dateTime.era(.narrow).year(.twoDigits).quarter(.narrow).month(.narrow).week(.weekOfMonth).day(.ordinalOfDayInMonth).weekday(.twoDigits))\")",
    ].joined(separator: "; ")
}.map { "VStack { \($0) }" }

private let extremeViewExpressions: [String] = extremeFormattedTitles + (hasSystem27_1 ? extremeViewsSinceSystem27_1 : []) + [
    "Text(\"a\").frame(width: 1e9, height: 1e9)",
    "TextField(\"a\", text: .constant(\"b\"), axis: .vertical).lineLimit(1...50)",
    "TextField(\"a\", text: .constant(\"b\"), axis: .vertical).lineLimit(50, reservesSpace: true)",
    "Text(\"a\").lineLimit(50...50).lineLimit(50, reservesSpace: true)",
    "Text(\"a\").opacity(-1).padding(-100000)",
    "ScrollView { LazyVStack(spacing: 1e9) { Text(\"a\"); Text(\"b\") } }.contentMargins(1e9)",
    "ScrollView { LazyVStack(spacing: -1e9) { Text(\"a\"); Text(\"b\") } }.contentMargins(-1e9)",
    "HStack(spacing: -1e9) { Text(\"a\"); Text(\"b\") }",
    "HStack(spacing: 1e9) { Text(\"a\"); Text(\"b\") }",
    "VStack(spacing: 1e9) { Text(\"a\"); Text(\"b\") }",
    "Text(\"a\").frame(width: 1e9, height: 1e9).drawingGroup()",
    "Button(\"b\") { }.font(.system(size: 1e9))",
    "Text(\"a\").clipShape(RoundedRectangle(cornerRadius: 1e9))",
    "RoundedRectangle(cornerRadius: -1e9).strokeBorder(.red, lineWidth: 1e9)",
    "Capsule().stroke(.blue, lineWidth: -1e9)",
    "UnevenRoundedRectangle(topLeadingRadius: 1e9, bottomTrailingRadius: -1e9).fill(.green)",
    "Button(\"b\") { }.tint(Color(red: -1e9, green: 1e9, blue: -1e9))",
    "Text(\"c\").padding(4).background(Color.red).colorMultiply(Color(white: -1e9))",
    "Text(\"d\").shadow(color: Color(hue: 1e9, saturation: -1e9, brightness: 1e9), radius: 1e9)",
    "Text(\"e\").foregroundStyle(Color(red: 1e9, green: -1e9, blue: 1e9, opacity: 1e9)).rotationEffect(.degrees(1e9))",
    "Text(\"f\").font(.system(size: -1e9).weight(.black).italic())",
    "Text(\"a\").frame(minWidth: 1e9, maxWidth: .infinity, minHeight: 1e9, maxHeight: .infinity).drawingGroup()",
    "ScrollView(.horizontal) { Text(\"a\").frame(maxWidth: .infinity, maxHeight: .infinity) }",
    "Text(\"a\").frame(minWidth: -1e9, maxWidth: .infinity).blur(radius: 1e9)",
    "Text(\"a\").frame(width: 1e9, height: 1e9).blur(radius: 1e9)",
    "Text(\"a\").frame(width: 1e9, height: 1e9).shadow(radius: 1e9).compositingGroup()",
    String(repeating: "VStack { ", count: 60) + "Text(\"deep\")" + String(repeating: " }", count: 60),
    String(repeating: "VStack { ", count: 90) + "Text(\"deep\")" + String(repeating: " }", count: 90),
    "Text(\"a\")" + String(repeating: ".padding(1)", count: 127),
    "Text(\"a\")" + String(repeating: ".background(.red, in: .capsule)", count: 127),
    String(repeating: "Text(\"a \\(", count: 40) + "Text(\"deep\")" + String(repeating: ")\")", count: 40),
    String(repeating: "Grid { GridRow { ", count: 30) + "Text(\"deep\")" + String(repeating: " } }", count: 30),
    String(repeating: "ViewThatFits { ", count: 40) + "Text(\"deep\")" + String(repeating: " }", count: 40),
    String(repeating: "LazyVGrid(columns: [GridItem()]) { ", count: 30) + "Text(\"deep\")" + String(repeating: " }", count: 30),
    String(repeating: "LazyHGrid(rows: [GridItem(), GridItem()]) { ", count: 30) + "Text(\"deep\")" + String(repeating: " }", count: 30),
    "LazyVGrid(columns: [GridItem(.fixed(1e9)), GridItem(.flexible(minimum: 1e9, maximum: 1e9), spacing: -1e9)], spacing: -1e9) { Text(\"a\"); Text(\"b\") }",
    "LazyVGrid(columns: [GridItem(.fixed(-1e9)), GridItem(.flexible(minimum: -1e9, maximum: -1e9)), GridItem(.flexible(minimum: -1e9, maximum: 1e9))]) { Text(\"a\"); Text(\"b\") }",
    "LazyVGrid(columns: Array(repeating: GridItem(.fixed(0)), count: 1000)) { Text(\"a\") }",
    "LazyVGrid(columns: []) { Text(\"a\") }",
    "LazyVGrid(columns: Array(repeating: GridItem(.flexible(minimum: 0, maximum: 1e9), spacing: -1e9), count: 50)) { Text(\"a\") }.frame(width: 1e9)",
    "LazyHGrid(rows: [GridItem(spacing: -1e9), GridItem(.fixed(1e-300), spacing: 1e9)], spacing: 1e9) { Text(\"a\"); Text(\"b\") }",
    "LinearGradient(colors: [], startPoint: UnitPoint(x: 1e9, y: -1e9), endPoint: UnitPoint(x: -1e9, y: 1e9))",
    "RadialGradient(colors: [.red], center: .center, startRadius: 1e9, endRadius: -1e9)",
    "Grid(horizontalSpacing: 1e9, verticalSpacing: -1e9) { GridRow { Text(\"a\"); Text(\"b\") } }",
    "Text(\"a\").frame(minWidth: 1e9, maxWidth: -1e9)",
    nested("ScrollView", 90),
    nested("ControlGroup", 90),
    "Grid { GridRow { Text(\"a\") } }" + String(repeating: ".padding(1)", count: 100),
    "Menu(content: { Text(\"a\") }, label: { Button(\"b\") { } })",
    "NavigationStack { NavigationLink(destination: { Text(\"a\") }, label: { Toggle(\"b\", isOn: $on) }) }",
    "Button(action: { }) { Menu(\"a\") { Text(\"b\") } }",
    "NavigationStack { NavigationLink(\"a\") { Text(\"b\") }.navigationTitle(String(repeating: \"long title \", count: 400)) }",
    String(repeating: "DisclosureGroup(\"a\") { ", count: 45) + "Text(\"deep\")" + String(repeating: " }", count: 45),
    nested("ZStack", 90),
    nested("HStack", 90),
    nested("LazyVStack", 90),
    nested("LazyHStack", 90),
    String(repeating: "Menu(content: { ", count: 45) + "Text(\"deep\")"
        + String(repeating: " }, label: { Text(\"b\") })", count: 45),
    String(repeating: "GroupBox(content: { ", count: 45) + "Text(\"deep\")"
        + String(repeating: " }, label: { Text(\"b\") })", count: 45),
    String(repeating: "LabeledContent(content: { ", count: 45) + "Text(\"deep\")"
        + String(repeating: " }, label: { Text(\"b\") })", count: 45),
    nested("Form", maximumNavigationNesting),
    nested("NavigationStack", maximumNavigationNesting),
    nested("TabView", maximumNavigationNesting),
    String(repeating: "TabView { Tab(\"t\", systemImage: \"star\") { NavigationStack { ", count: maximumNavigationNesting / 2) + "Text(\"deep\")"
        + String(repeating: " } } }", count: maximumNavigationNesting / 2),
    String(repeating: "TabView { Text(\"a\").tabItem { Text(\"a\") }; NavigationStack { ", count: maximumNavigationNesting / 2) + "Text(\"deep\")"
        + String(repeating: " } }", count: maximumNavigationNesting / 2),
    String(repeating: "NavigationStack { VStack { NavigationLink(\"a\") { Text(\"b\") }; ", count: maximumNavigationNesting) + "Text(\"deep\")"
        + String(repeating: " }.navigationTitle(\"t\") }", count: maximumNavigationNesting),
    String(repeating: "NavigationStack { Text(\"a\").navigationDestination(isPresented: .constant(true)) { ", count: maximumNavigationNesting) + "Text(\"deep\")"
        + String(repeating: " } }", count: maximumNavigationNesting),
    "NavigationStack { Text(\"a\").navigationDestination(item: .constant(5)) { number in Text(\"\\(number)\").frame(width: 1e9, height: 1e9) } }",
    nested("ViewThatFits", 90),
    String(repeating: "Grid { GridRow { ", count: 45) + "Text(\"deep\")" + String(repeating: " } }", count: 45),
    "Text(\"a\")" + String(repeating: ".scaleEffect(1e9)", count: 40),
    "Text(\"a\")" + String(repeating: ".scaleEffect(1e9)", count: 40) + ".scaleEffect(0)",
    nested("List", 90),
    nested("Section", 90),
    nested("Group", 90),
    String(repeating: "Form { ", count: maximumNavigationNesting) + "Text(\"deep\")" + String(repeating: " }.formStyle(.columns)", count: maximumNavigationNesting),
    String(repeating: "List { ", count: 45) + "Text(\"deep\")" + String(repeating: " }.listStyle(.sidebar)", count: 45),
    String(repeating: "ControlGroup { ", count: 45) + "Text(\"deep\")" + String(repeating: " }.controlGroupStyle(.palette)", count: 45),
    String(repeating: "Menu { ", count: 45) + "Text(\"deep\")" + String(repeating: " } label: { Text(\"m\") }.menuStyle(.button)", count: 45),
    String(repeating: "GroupBox { ", count: 45) + "Text(\"deep\")" + String(repeating: " }.groupBoxStyle(.automatic)", count: 45),
    String(repeating: "List { ", count: 45) + "Text(\"deep\")" + String(repeating: " }.listStyle(.bordered)", count: 45),
    String(repeating: "List { ", count: 45) + "Text(\"deep\")" + String(repeating: " }.listStyle(.inset)", count: 45),
    String(repeating: "List { ", count: 45) + "Text(\"deep\")" + String(repeating: " }.listStyle(.plain)", count: 45),
    String(repeating: "ControlGroup { ", count: 45) + "Text(\"deep\")" + String(repeating: " }.controlGroupStyle(.menu)", count: 45),
    String(repeating: "ControlGroup { ", count: 45) + "Text(\"deep\")" + String(repeating: " }.controlGroupStyle(.compactMenu)", count: 45),
    String(repeating: "ControlGroup { ", count: 45) + "Text(\"deep\")" + String(repeating: " }.controlGroupStyle(.navigation)", count: 45),
    String(repeating: "Menu { ", count: 45) + "Text(\"deep\")" + String(repeating: " } label: { Text(\"m\") }.menuStyle(.borderlessButton)", count: 45),
    String(repeating: "Menu { ", count: 45) + "Text(\"deep\")" + String(repeating: " } label: { Text(\"m\") }.menuStyle(.borderedButton)", count: 45),
    String(repeating: "Toggle(isOn: $on) { ", count: 45) + "Text(\"deep\")" + String(repeating: " }", count: 45) + ".toggleStyle(.button)",
    String(repeating: "Toggle(isOn: $on) { ", count: 45) + "Text(\"deep\")" + String(repeating: " }", count: 45) + ".toggleStyle(.switch)",
    String(repeating: "VStack { Button(\"b\") { }; ", count: 45) + "Text(\"deep\")" + String(repeating: " }", count: 45) + ".buttonStyle(.borderedProminent)",
    String(repeating: "VStack { Button(\"b\") { }; ", count: 45) + "Text(\"deep\")" + String(repeating: " }", count: 45) + ".buttonStyle(.accessoryBar)",
    String(repeating: "VStack { Button(\"b\") { }; ", count: 45) + "Text(\"deep\")" + String(repeating: " }", count: 45) + ".buttonStyle(.link)",
    String(repeating: "ProgressView(value: 0.5) { ", count: 45) + "Text(\"deep\")" + String(repeating: " }", count: 45) + ".progressViewStyle(.circular)",
    String(repeating: "Gauge(value: 0.5) { ", count: 45) + "Text(\"deep\")" + String(repeating: " }", count: 45) + ".gaugeStyle(.accessoryCircular)",
    String(repeating: "Gauge(value: 0.5) { ", count: 45) + "Text(\"deep\")" + String(repeating: " }", count: 45) + ".gaugeStyle(.linearCapacity)",
    String(repeating: "Label { ", count: 45) + "Text(\"deep\")" + String(repeating: " } icon: { Image(systemName: \"star\") }", count: 45) + ".labelStyle(.iconOnly)",
    String(repeating: "List { Form { ", count: maximumNavigationNesting) + "Text(\"deep\")" + String(repeating: " } }", count: maximumNavigationNesting),
    String(repeating: "GlassEffectContainer { ", count: 45) + "Text(\"deep\").glassEffect()" + String(repeating: " }", count: 45),
    "Toggle(\"t\", isOn: $on)" + String(repeating: ".toggleStyle(.switch)", count: 127),
    "Button(\"b\") { }" + String(repeating: ".buttonStyle(.bordered)", count: 127),
    "Gauge(value: 0.5) { Text(\"g\") }" + String(repeating: ".gaugeStyle(.linearCapacity)", count: 126),
    "Toggle(isOn: $on) { Button(\"b\") { } }.toggleStyle(.button)",
    "Button(action: { }) { Toggle(\"t\", isOn: $on).toggleStyle(.button) }",
    String(repeating: "VStack { Toggle(\"t\", isOn: $on); ", count: 45) + "Text(\"deep\")" + String(repeating: " }.toggleStyle(.button)", count: 45),
    nested("GroupBox", 45),
    String(repeating: "Color.clear.chartBackground { _ in ", count: 45) + "Text(\"deep\")" + String(repeating: " }", count: 45),
    String(repeating: "Color.clear.chartOverlay { _ in ", count: 45) + "Text(\"deep\")" + String(repeating: " }", count: 45),
    String(repeating: "ProgressView(value: 0.5) { ", count: 45) + "Text(\"deep\")" + String(repeating: " }", count: 45),
    String(repeating: "Gauge(value: 0.5) { ", count: 45) + "Text(\"deep\")" + String(repeating: " }", count: 45),
    String(repeating: "List { Section(\"s\") { ", count: 45) + "Text(\"deep\")" + String(repeating: " } }", count: 45),
    "ProgressView(value: 1e9, total: -1e9)",
    "ProgressView(value: 0, total: 0)",
    "ProgressView(\"x\", value: 0, total: 0)",
    "ProgressView(value: 0, total: 0) { Text(\"a\") } currentValueLabel: { Text(\"b\") }",
    "ProgressView(value: -1e9, total: 1e-300)",
    "Gauge(value: -1e9) { Text(\"g\") }",
    String(repeating: "Stepper(value: $n) { ", count: 45) + "Text(\"deep\")" + String(repeating: " }", count: 45),
    String(repeating: "Slider(value: $v) { ", count: 45) + "Text(\"deep\")" + String(repeating: " }", count: 45),
    String(repeating: "Slider(value: $v, in: 0...1) { Text(\"s\") } minimumValueLabel: { ", count: 45) + "Text(\"deep\")"
        + String(repeating: " } maximumValueLabel: { Text(\"m\") }", count: 45),
    "Button(action: { }) { Stepper(\"a\", value: $n) }",
    "Stepper(value: $n) { Button(\"b\") { } }",
    "Slider(value: $v) { Toggle(\"c\", isOn: $on) }",
    "Button(action: { }) { Slider(value: $v) }",
    "TextField(\"a\", text: $s, axis: .vertical).lineLimit(1_000_000_000)",
    "TextField(\"a\", text: $s, axis: .vertical).lineLimit(-1_000_000_000)",
    "Slider(value: $v, in: -1e9...1e9)",
    String(repeating: "AsyncImage(url: nil) { $0.resizable() } placeholder: { ", count: 40) + "Text(\"deep\")" + String(repeating: " }", count: 40),
    String(repeating: "AsyncImage(url: nil) { phase in switch phase { case .success(let image): image; default: ", count: 30) + "Text(\"deep\")" + String(repeating: " } }", count: 30),
    "Text(\"a\").background(.quaternary.opacity(1_000_000_000))",
    "Text(\"a\").background(.tint.opacity(-1_000_000_000))",
    "Text(\"a\").foregroundStyle(.secondary.opacity(0))",
    "Circle().fill(.background.secondary.opacity(1_000_000_000))",
    "Text(\"a\").labelStyle(.iconOnly).buttonStyle(.bordered)",
    "Stepper(\"s\", value: $n, in: 1_000_000_000...1_000_000_000, step: 1_000_000_000)",
    "LazyVGrid(columns: [GridItem(.adaptive(minimum: 1), spacing: 0)]) { ForEach(0..<12) { index in Text(\"\\(index)\") } }.frame(width: 1e9, height: 1e9)",
    "LazyHGrid(rows: [GridItem(.adaptive(minimum: 1, maximum: 1e9), spacing: 0)]) { Text(\"a\") }.frame(width: 1e9, height: 1e9)",
    "ScrollView(.horizontal) { LazyVGrid(columns: [GridItem(.adaptive(minimum: 1))]) { ForEach(0..<100) { index in Text(\"\\(index)\") } } }",
    String(repeating: "ScrollViewReader { _ in ScrollView { ", count: 40) + "Text(\"deep\")" + String(repeating: " } }", count: 40),
] + extremeChartScaleDomains + extremeChartDates

private let extremeDateBounds: [(String, String)] = [
    ("Date(timeIntervalSinceReferenceDate: -1e12)", "Date(timeIntervalSinceReferenceDate: 1e12)"),
    ("Date.distantPast", "Date.distantFuture"),
    ("Date(timeIntervalSinceReferenceDate: 0)", "Date(timeIntervalSinceReferenceDate: 0)"),
    ("Date(timeIntervalSinceReferenceDate: 1e12)", "Date(timeIntervalSinceReferenceDate: 1e12)"),
]

private func extremeDateChart(from lower: String, to upper: String, unit: String?) -> String {
    let unitArgument = unit.map { ", unit: .\($0)" } ?? ""
    let marks = [lower, upper].map { date in
        let x = ".value(\"d\", \(date)\(unitArgument))"
        return "BarMark(x: \(x), y: .value(\"v\", 1)); LineMark(x: \(x), y: .value(\"v\", 2)); PointMark(x: \(x), y: .value(\"v\", 3)); "
            + "AreaMark(x: \(x), y: .value(\"v\", 4)); RuleMark(x: \(x)); RectangleMark(x: \(x), y: .value(\"v\", 5)); PointMark(x: .value(\"v\", 6), y: \(x))"
    }
    let span = "BarMark(xStart: .value(\"s\", \(lower)\(unitArgument)), xEnd: .value(\"e\", \(upper)\(unitArgument)), y: .value(\"t\", \"a\"))"
    return "Chart { \(marks.joined(separator: "; ")); \(span) }.chartLegend(.hidden).frame(width: 300, height: 200)"
}

private let mismatchedDateCharts: [String] = [
    "Chart { PointMark(x: .value(\"x\", 3), y: .value(\"y\", 2)) }.chartXScale(domain: Date.distantPast...Date.distantFuture)",
    "Chart { PointMark(x: .value(\"x\", Date.distantPast), y: .value(\"y\", 2)) }.chartXScale(domain: -1_000_000_000...1_000_000_000)",
    "Chart { BarMark(x: .value(\"x\", \"k\"), y: .value(\"y\", 2)) }.chartYScale(domain: Date.distantPast...Date.distantFuture)",
    "Chart { PointMark(x: .value(\"x\", Date.distantFuture), y: .value(\"y\", 2)); PointMark(x: .value(\"x\", 1e9), y: .value(\"y\", 2)); BarMark(x: .value(\"x\", \"k\"), y: .value(\"y\", 2)) }.chartLegend(.hidden)",
    "Chart { ForEach(0..<4_000, id: \\.self) { index in LineMark(x: .value(\"d\", Date(timeIntervalSinceReferenceDate: Double(index) * 3_600)), y: .value(\"v\", index % 17)) } }.chartLegend(.hidden)",
]

private let chartFarPast = "Date(timeIntervalSinceReferenceDate: -1e12)"
private let chartFarFuture = "Date(timeIntervalSinceReferenceDate: 1e12)"
private let nearDate = "Date(timeIntervalSince1970: 1_700_000_000)"

private let binnedDatesAgainstExtremeDomains: [String] = chartDateUnitNames.flatMap { unit in
    [
        "Chart { BarMark(x: .value(\"t\", \(nearDate), unit: .\(unit)), y: .value(\"v\", 1)); LineMark(x: .value(\"t\", \(nearDate), unit: .\(unit)), y: .value(\"v\", 2)) }.chartXScale(domain: \(chartFarPast)...\(chartFarFuture))",
        "Chart { BarMark(x: .value(\"v\", 1), y: .value(\"t\", \(nearDate), unit: .\(unit))) }.chartYScale(domain: \(chartFarPast)...\(chartFarFuture))",
        "Chart { BarMark(x: .value(\"t\", \(chartFarPast), unit: .\(unit)), y: .value(\"v\", 1)); BarMark(x: .value(\"t\", \(chartFarFuture), unit: .\(unit)), y: .value(\"v\", 2)) }.chartXScale(domain: \(nearDate)...\(nearDate).addingTimeInterval(1))",
        "Chart { BarMark(xStart: .value(\"s\", \(chartFarPast), unit: .\(unit)), xEnd: .value(\"e\", \(chartFarFuture), unit: .\(unit)), y: .value(\"v\", \"a\")) }.chartXScale(domain: \(nearDate)...\(nearDate).addingTimeInterval(60))",
        "Chart { BarMark(x: .value(\"v\", \"a\"), yStart: .value(\"s\", \(chartFarPast), unit: .\(unit)), yEnd: .value(\"e\", \(chartFarFuture), unit: .\(unit))); RuleMark(x: .value(\"v\", \"c\"), yStart: .value(\"s\", \(chartFarPast), unit: .\(unit)), yEnd: .value(\"e\", \(chartFarFuture), unit: .\(unit))); RectangleMark(x: .value(\"v\", \"b\"), yStart: .value(\"s\", \(chartFarPast), unit: .\(unit)), yEnd: .value(\"e\", \(chartFarFuture), unit: .\(unit))) }.chartYScale(domain: \(nearDate)...\(nearDate).addingTimeInterval(60))",
    ]
}

private let extremeChartDates: [String] = mismatchedDateCharts + binnedDatesAgainstExtremeDomains + extremeDateBounds.flatMap { lower, upper in
    ([nil] + chartDateUnitNames).map { extremeDateChart(from: lower, to: upper, unit: $0) }
        + ["chartXScale", "chartYScale"].map { modifier in
            "Chart { PointMark(x: .value(\"x\", \(lower)), y: .value(\"y\", \(upper))) }.\(modifier)(domain: \(lower)...\(upper)).frame(width: 200, height: 100)"
        }
}

private let extremeChartScaleDomains: [String] = [
    "-1_000_000_000...1_000_000_000", "0...0", "1_000_000_000...1_000_000_000", "0.0...1e-300", "-1e9...(-1e9)", "1e9...1e9",
].flatMap { domain in
    ["chartXScale", "chartYScale"].map { modifier in
        "Chart { PointMark(x: .value(\"x\", 1), y: .value(\"y\", 2.5)); BarMark(x: .value(\"x\", 3), y: .value(\"y\", -4.0)) }.\(modifier)(domain: \(domain)).frame(width: 200, height: 100)"
    }
} + nestedPickers + extremePresentations + extremeSplitViews + nestedForms + extremeContentUnavailableViews

private let extremeGeometryReaders: [String] = [
    String(repeating: "GeometryReader { proxy in VStack { Text(\"\\(proxy.size.width)\"); ", count: maximumCostlyContainerNesting) + "Text(\"deep\")" + String(repeating: " } }", count: maximumCostlyContainerNesting),
    "GeometryReader { proxy in Color.red.frame(width: proxy.size.width * 1000, height: proxy.size.height * 1000) }.frame(width: 1e9, height: 1e9)",
    "ScrollView { VStack { ForEach(0..<60) { index in GeometryReader { proxy in Text(\"\\(index) \\(proxy.size.width)\") } } } }",
    "HStack { GeometryReader { proxy in Text(String(repeating: \"wide \", count: 2000)).frame(width: proxy.size.width) }.fixedSize() }",
]

private let extremeContentUnavailableViews: [String] = [
    "ContentUnavailableView { Label(String(repeating: \"t \", count: 400), systemImage: \"tray\") } description: { Text(String(repeating: \"long \", count: 2000)) } actions: { ForEach(0..<500) { index in Button(\"b \\(index)\") { } } }",
    "ContentUnavailableView { Text(\"t\") } actions: { VStack { ForEach(0..<200) { index in Text(\"\\(index)\") } } }.frame(width: 1e9, height: 1e9)",
    "VStack { ForEach(0..<40) { index in ContentUnavailableView { Text(\"t \\(index)\") } description: { Text(\"d\") } } }",
    String(repeating: "ContentUnavailableView { Text(\"t\") } actions: { ", count: maximumUnavailableViewNesting) + "Text(\"deep\")" + String(repeating: " }", count: maximumUnavailableViewNesting),
    String(repeating: "ContentUnavailableView { ", count: maximumUnavailableViewNesting) + "Text(\"deep\")" + String(repeating: " } description: { Text(String(repeating: \"long \", count: 200)) }", count: maximumUnavailableViewNesting),
]

private let nestedForms: [String] = [
    String(repeating: "Form { Text(\"a\"); ", count: maximumNavigationNesting) + "Text(\"deep\")" + String(repeating: " }.formStyle(.grouped)", count: maximumNavigationNesting),
    String(repeating: "Form { Section(\"s\") { ", count: maximumNavigationNesting) + "Text(\"deep\")" + String(repeating: " } }.formStyle(.grouped)", count: maximumNavigationNesting),
    "Form { ForEach(0..<100) { index in Text(\"row \\(index)\") } }.formStyle(.grouped)",
    "Form { ForEach(0..<200) { index in Text(\"row \\(index)\") } }.formStyle(.columns).frame(width: 1e9)",
    "List { ForEach(0..<500) { index in Text(\"row \\(index)\") } }.frame(width: 1e9)",
]

private let extremeSplitViews: [String] = [
    String(repeating: "NavigationSplitView { Text(\"s\") } detail: { ", count: maximumNavigationNesting) + "Text(\"deep\")"
        + String(repeating: " }", count: maximumNavigationNesting),
    String(repeating: "NavigationSplitView { Text(\"s\") } content: { NavigationStack { ", count: maximumNavigationNesting / 2) + "Text(\"deep\")"
        + String(repeating: " } } detail: { Text(\"d\") }", count: maximumNavigationNesting / 2),
    "NavigationSplitView { List(0..<500, id: \\.self) { index in Text(\"row \\(index)\") }.navigationTitle(String(repeating: \"t \", count: 400)) } detail: { Text(\"a\").frame(width: 1e9, height: 1e9) }",
]

private let extremePresentations: [String] = [
    "Text(\"a\").sheet(isPresented: .constant(true)) { Text(\"b\").frame(width: 1e9, height: 1e9) }",
    "Text(\"a\").popover(isPresented: .constant(true)) { Text(\"b\").frame(width: -1e9, height: 1e9) }",
    String(repeating: "Text(\"a\").sheet(isPresented: .constant(true)) { ", count: maximumNavigationNesting) + "Text(\"deep\")"
        + String(repeating: " }", count: maximumNavigationNesting),
    "Text(\"a\").alert(\"t\", isPresented: .constant(true)) { ForEach(0..<500) { index in Button(\"b \\(index)\") { } } } message: { Text(String(repeating: \"long \", count: 2000)) }",
    "Text(\"a\").confirmationDialog(String(repeating: \"title \", count: 2000), isPresented: .constant(true), titleVisibility: .visible) { ForEach(0..<500) { index in Button(\"b \\(index)\") { } } }",
    "VStack { ForEach(0..<300) { index in Text(\"\\(index)\").sheet(isPresented: .constant(true)) { Text(\"s\") } } }",
    "Text(\"a\").sheet(isPresented: .constant(true)) { NavigationStack { List(0..<500, id: \\.self) { index in NavigationLink(\"row \\(index)\") { Text(\"d\") } }.navigationTitle(String(repeating: \"t \", count: 400)) } }",
]

private let nestedPickers: [String] = ["radioGroup", "segmented", "menu", "inline", "automatic", "palette"].map { style in
    String(repeating: "Picker(\"p\", selection: $n) { Text(\"a\").tag(0); ", count: maximumNavigationNesting) + "Text(\"deep\").tag(1)"
        + String(repeating: " }.pickerStyle(.\(style))", count: maximumNavigationNesting)
} + [
    String(repeating: "Picker(selection: $n) { Text(\"a\").tag(0) } label: { ", count: maximumNavigationNesting) + "Text(\"deep\")"
        + String(repeating: " }", count: maximumNavigationNesting),
    "Picker(\"p\", selection: $n) { ForEach(0..<500) { row in Text(\"row \\(row)\") } }.pickerStyle(.radioGroup)",
    "Picker(\"p\", selection: $n) { ForEach(0..<500) { row in Text(\"row \\(row)\") } }.pickerStyle(.segmented).frame(width: 1e9)",
] + extremeDateViews

private let farFuture = "Date(timeIntervalSince1970: 999_999_999_999)"
private let farPast = "Date(timeIntervalSince1970: -990_000_000_000)"
private let extremeDateViews: [String] = ["compact", "field", "stepperField", "graphical"].flatMap { style in
    [
        "DatePicker(\"d\", selection: .constant(\(farFuture))).datePickerStyle(.\(style))",
        "DatePicker(\"d\", selection: .constant(\(farPast)), in: \(farPast)...\(farFuture)).datePickerStyle(.\(style))",
        "DatePicker(\"d\", selection: .constant(\(farFuture)), in: \(farFuture)...\(farFuture), displayedComponents: .hourAndMinute).datePickerStyle(.\(style))",
    ]
} + ["time", "date", "relative", "offset", "timer"].flatMap { style in
    ["Text(\(farFuture), style: .\(style))", "Text(\(farPast), style: .\(style))"]
} + [
    "Text(\(farFuture), format: .dateTime.year().month().day().hour().minute())",
    "Text(\(farPast).formatted(date: .complete, time: .complete))",
]

@MainActor
@Test("Extreme view arguments do not crash the host", arguments: extremeViewExpressions)
func extremeViewArgumentsDoNotCrash(expression: String) throws {
    let chartsImport = expression.contains(".chart") ? "import Charts\n" : ""
    let source = """
    \(chartsImport)import SwiftUI

    struct ContentView: View {
        @State private var n = 0
        @State private var v = 0.5
        @State private var on = false
        @State private var s = ""

        var body: some View {
            \(expression)
        }
    }
    """
    guard case .compiled(let compiled) = compileProgram(source: source) else {
        Issue.record("engine rejected \(expression)")
        return
    }
    guard case .rendered(let view) = evaluateRootView(compiled).outcome else {
        Issue.record("engine did not produce a view")
        return
    }
    let start = ContinuousClock.now
    _ = snapshotPNG(of: InterpretedView(node: view))
    _ = snapshotPNG(of: InterpretedView(node: view), inFixedSize: CGSize(width: 400, height: 400))
    #expect(ContinuousClock.now - start < extremeDrawLimit, "drawing took too long, so this view may lay out in exponential time")
}

private func lazyStacksNestedInLazyRows(_ levels: Int) -> String {
    let structs = (0..<levels).map { level in
        let inner = level + 1 < levels ? "Level\(level + 1)()" : "Text(\"deep\")"
        return "struct Level\(level): View {\n    var body: some View {\n        LazyVStack {\n            ForEach(0..<1, id: \\.self) { _ in\n                \(inner)\n            }\n        }\n    }\n}"
    }
    return "import SwiftUI\n\n" + structs.joined(separator: "\n\n") + "\n\nstruct ContentView: View {\n    var body: some View {\n        ScrollView { Level0() }.frame(width: 300, height: 300)\n    }\n}\n"
}

@MainActor
@Test("Lazy stacks nested in lazy rows down to the view depth limit draw within the time limit, and one level deeper stops with a typed failure", arguments: [(42, false), (43, true)])
func lazyStacksNestedInLazyRowsDrawOrStop(levels: Int, stops: Bool) throws {
    guard case .compiled(let compiled) = compileProgram(source: lazyStacksNestedInLazyRows(levels)) else {
        Issue.record("engine rejected \(levels) nested lazy stacks")
        return
    }
    let start = ContinuousClock.now
    let (result, failure) = evaluateRootView(compiled) { _, session -> RuntimeTrap? in
        _ = drawSettled(session) { view, report, stop in
            snapshotPNG(of: InterpretedView(node: view, reportGeometry: report, recordLayoutStop: stop, lazyRows: session.lazyRowHandlers))
        }
        return session.shapeFailure
    }
    #expect(ContinuousClock.now - start < extremeDrawLimit, "drawing \(levels) nested lazy stacks took too long")
    switch result.outcome {
    case .rendered:
        #expect(failure?.cause == (stops ? .viewTreeTooLarge : nil), "\(String(describing: failure))")
    case .trapped(let trap):
        #expect(stops && trap.cause == .viewTreeTooLarge, "\(trap)")
    default:
        Issue.record("engine did not produce a view: \(result.outcome)")
    }
}

@MainActor
@Test("Lazy stacks nested three rows wide and 20 levels deep stop at the node limit within the time limit, as the eager path did")
func wideNestedLazyStacksStopQuickly() throws {
    let body = String(repeating: "LazyVStack { ForEach(0..<3, id: \\.self) { _ in ", count: 20) + "Text(\"deep\")" + String(repeating: " } }", count: 20)
    let source = "import SwiftUI\n\nstruct ContentView: View {\n    var body: some View {\n        ScrollView {\n            \(body)\n        }\n        .frame(width: 300, height: 300)\n    }\n}\n"
    guard case .compiled(let compiled) = compileProgram(source: source) else {
        Issue.record("engine rejected the wide nested lazy stacks")
        return
    }
    let start = ContinuousClock.now
    let (result, failure) = evaluateRootView(compiled) { _, session -> RuntimeTrap? in
        _ = drawSettled(session) { view, report, stop in
            snapshotPNG(of: InterpretedView(node: view, reportGeometry: report, recordLayoutStop: stop, lazyRows: session.lazyRowHandlers))
        }
        return session.shapeFailure
    }
    #expect(ContinuousClock.now - start < extremeDrawLimit, "the wide nest took \(ContinuousClock.now - start)")
    switch result.outcome {
    case .rendered:
        #expect(failure?.cause == .viewTreeTooLarge, "\(String(describing: failure))")
    case .trapped(let trap):
        #expect(trap.cause == .viewTreeTooLarge, "\(trap)")
    default:
        Issue.record("unexpected outcome \(result.outcome)")
    }
}

@MainActor
@Test("A chart over more dates than the view limit allows stops with a typed failure")
func aChartOverTenThousandDatesStopsAtTheViewLimit() throws {
    let source = """
    import Charts
    import SwiftUI

    struct ContentView: View {
        var body: some View {
            Chart {
                ForEach(0..<10_000, id: \\.self) { index in
                    LineMark(x: .value("Day", Date(timeIntervalSince1970: Double(index) * 3_600)), y: .value("Value", index % 17))
                }
            }
        }
    }
    """
    guard case .compiled(let compiled) = compileProgram(source: source) else {
        Issue.record("engine rejected the program")
        return
    }
    let start = ContinuousClock.now
    let result = evaluateRootView(compiled)
    guard case .trapped(let trap) = result.outcome else {
        Issue.record("expected the view limit to stop the program, got \(result.outcome)")
        return
    }
    #expect(trap.cause == .viewTreeTooLarge)
    #expect(ContinuousClock.now - start < .seconds(2))
}

private func extremeReaderSource(_ expression: String) -> String {
    """
    import SwiftUI

    struct ContentView: View {
        var body: some View {
            \(expression)
        }
    }
    """
}

private func unmeasuredGeometryReaders(in node: ViewNode) -> Int {
    let own = node.api == geometryReaderViewAPI && node.boolBinding(2)?.value != true ? 1 : 0
    return node.arguments.reduce(own) { count, argument in
        switch argument {
        case .view(let child)?: count + unmeasuredGeometryReaders(in: child)
        case .views(let children)?: count + children.reduce(0) { $0 + unmeasuredGeometryReaders(in: $1) }
        default: count
        }
    }
}

@MainActor
private func drawExtremeReaders(_ expression: String, in fixedSize: CGSize? = nil) -> (outcome: ViewOutcome, settled: Bool, drewImage: Bool, time: Duration)? {
    guard case .compiled(let compiled) = compileProgram(source: extremeReaderSource(expression)) else { return nil }
    let session = ProgramSession(compiled)
    defer { _ = session.close() }
    let start = ContinuousClock.now
    let settled = drawSettled(session) { view, report, _ in
        let drawn = InterpretedView(node: view, reportGeometry: report)
        return fixedSize.map { snapshotPNG(of: drawn, inFixedSize: $0) } ?? snapshotPNG(of: drawn)
    }
    return (session.outcome, settled?.isSettled ?? false, settled?.drawn != nil, start.duration(to: .now))
}

@MainActor
@Test("Extreme GeometryReader programs draw their content within the time limit or stop with a typed failure", arguments: extremeGeometryReaders)
func extremeGeometryReadersDrawTheirContent(expression: String) throws {
    for fixedSize in [nil, CGSize(width: 400, height: 400)] {
        try checkExtremeReadersDrawTheirContent(expression, in: fixedSize)
    }
}

@MainActor
private func checkExtremeReadersDrawTheirContent(_ expression: String, in fixedSize: CGSize?) throws {
    let drawn = try #require(drawExtremeReaders(expression, in: fixedSize), "engine rejected \(expression)")
    #expect(drawn.time < extremeDrawLimit * 2, "drawing took \(drawn.time), so this view may lay out in exponential time")
    switch drawn.outcome {
    case .rendered(let view):
        #expect(drawn.settled, "sizes did not settle within \(maximumSettlingDraws) draws")
        #expect(drawn.drewImage || fixedSize == nil, "nothing was drawn in \(String(describing: fixedSize))")
        #expect(!drawn.drewImage || unmeasuredGeometryReaders(in: view) == 0, "readers were never measured in \(String(describing: fixedSize)), so their content was never drawn")
    case .trapped(let trap):
        #expect(trap.cause == .invalidViewArgument, "stopped with \(trap.reason)")
    default:
        Issue.record("unexpected outcome \(drawn.outcome)")
    }
}

@MainActor
@Test("Readers nested one deeper than the container limit stop once drawn")
func readersNestedBeyondTheLimitStopOnceDrawn() throws {
    let depth = maximumCostlyContainerNesting + 1
    let expression = String(repeating: "GeometryReader { _ in ", count: depth) + "Text(\"deep\")" + String(repeating: " }", count: depth)
    let drawn = try #require(drawExtremeReaders(expression))
    guard case .trapped(let trap) = drawn.outcome else {
        Issue.record("expected readers nested \(depth) deep to stop, got \(drawn.outcome)")
        return
    }
    #expect(trap.cause == .containersNestedTooDeeply)
}

private func nodeHoldingStringBinding(_ root: ViewNode) -> (ViewNode, Int)? {
    for (index, argument) in root.arguments.enumerated() {
        switch argument {
        case .stringBinding?: return (root, index)
        case .view(let child)?: if let found = nodeHoldingStringBinding(child) { return found }
        case .views(let children)?:
            for child in children {
                if let found = nodeHoldingStringBinding(child) { return found }
            }
        default: break
        }
    }
    return nil
}

private func firstStringBindingValue(_ root: ViewNode) -> String? {
    for argument in root.arguments {
        switch argument {
        case .stringBinding(_, let value)?: return value
        case .view(let child)?: if let value = firstStringBindingValue(child) { return value }
        case .views(let children)?:
            for child in children {
                if let value = firstStringBindingValue(child) { return value }
            }
        default: break
        }
    }
    return nil
}

@MainActor
private func waitUntilIdle(_ model: ProgramModel) async -> Bool {
    let deadline = ContinuousClock.now + mainActorWaitLimit
    while !model.isIdle, ContinuousClock.now < deadline {
        try? await Task.sleep(for: .milliseconds(5))
    }
    return model.isIdle
}

private func boundValue(after step: InteractionStep, in root: ViewNode) -> Bool? {
    let arguments = EngineControls.bindings(in: root)
    switch step {
    case .press, .doubleClick, .hold, .submit, .scroll, .rowAction:
        return nil
    case .toggle(let position, let value):
        guard arguments.indices.contains(position), case .boolBinding(_, let current) = arguments[position] else { return false }
        return current == value
    case .type(let position, let text):
        guard arguments.indices.contains(position) else { return false }
        switch arguments[position] {
        case .stringBinding(_, let current): return current == text
        case .intBinding, .doubleBinding, .optionalIntBinding, .optionalDoubleBinding: return nil
        default: return false
        }
    }
}

@Suite("Live windows", .serialized)
struct LiveWindowTests {
    @MainActor
    @Test("Interactive program matches swiftc after every step", arguments: Interaction.all)
    func interactiveProgramMatchesSwiftc(interaction: Interaction) async throws {
        try await checkInteractiveProgram(interaction)
    }

    @MainActor
    @Test("A handful of interactive programs also match swiftc in the erased bridge shape", arguments: erasedShapeInteractions)
    func interactiveProgramMatchesSwiftcErased(interaction: Interaction) async throws {
        try await checkInteractiveProgram(interaction, shape: .erased)
    }

    @MainActor
    @Test("A handful of interactive programs also match swiftc in the round 46 typed slot shape", arguments: erasedShapeInteractions)
    func interactiveProgramMatchesSwiftcInTypedSlots(interaction: Interaction) async throws {
        try await checkInteractiveProgram(interaction, shape: .typed)
    }

    @Test("UI stays within its time budget", arguments: uiBudgets)
    func uiStaysWithinItsTimeBudget(budget: UIBudget) async throws {
        try await checkUIBudget(budget)
    }

    @Test("paperplane time fails on a step with no control", arguments: missingControlSteps)
    func duiTimeFailsOnAMissingControl(steps: String) async throws {
        let source = try String(contentsOf: ConformanceLayout.repositoryRoot.appending(path: "Benchmarks/ui-rows.swift"), encoding: .utf8)
        try await checkDuiTimeFails(source: source, steps: steps, message: "found no control")
    }

    @Test("paperplane render --live draws a program whose task never ends, and one whose task ends")
    func duiRenderLiveDrawsProgramsWithTasks() async throws {
        try await checkDuiRenderLive(source: tickingProgram, expectsNote: true)
        try await checkDuiRenderLive(source: finishingTaskProgram, expectsNote: false)
    }

    @Test("Callbacks that feed themselves leave the main thread free")
    func callbacksThatFeedThemselvesLeaveTheMainThreadFree() async throws {
        try await checkSelfFeedingCallbacks()
    }

    @Test("Animations from withAnimation and animation(_:value:) reach SwiftUI")
    func animationsReachSwiftUI() async throws {
        try await checkAnimationsReachSwiftUI()
    }

    @Test("Animations that repeat forever or never end leave the main thread free")
    func repeatingAnimationsLeaveTheMainThreadFree() async throws {
        try await checkSelfFeedingCallbacks(repeatingAnimationProgram, animates: true)
    }

    @Test("Animations with extreme numbers run without crashing or stalling the host")
    func extremeAnimationsRun() async throws {
        try await checkSelfFeedingCallbacks(extremeAnimationsProgram, animates: true)
    }

    @Test("Focus sites that fight over one focus state leave the main thread free")
    func focusSitesThatFightLeaveTheMainThreadFree() async throws {
        try await checkSelfFeedingCallbacks(fightingFocusProgram)
    }

    @Test("A stopped program shows a failure notice inside its bounds and reports the failure to the host")
    func aStoppedProgramShowsItsFailure() async throws {
        try await checkAStoppedProgramShowsItsFailure()
    }

    @Test("The SwiftUI tasks of a program that stops all end")
    func tasksEndWhenTheProgramStops() async throws {
        try await checkTasksEndWhenTheProgramStops()
    }

    @Test("A lazy row's task starts when SwiftUI shows the row, is cancelled when it scrolls out and starts again when it comes back")
    func lazyRowTasksFollowScrolling() async throws {
        try await checkLazyRowTasksFollowScrolling()
    }

    @Test("A trap in a lazy row stops the program only when scrolling reaches the row")
    func aTrapInALazyRowStopsOnlyWhenReached() async throws {
        try await checkATrapInARowReachedOnlyByScrolling()
    }

    @Test("A deferred lazy row built after it left the viewport runs no onAppear, so every row shown is one SwiftUI shows")
    func deferredRowsBuiltOffscreenDoNotAppear() async throws {
        try await checkDeferredRowsBuiltOffscreenDoNotAppear()
    }

    @Test("Two ProgramViews of one lazy model both draw its rows")
    func twoProgramViewsOfOneLazyModelDrawRows() async throws {
        try await checkTwoProgramViewsOfOneLazyModelDrawRows()
    }

    @Test("A ProgramView handed a new model never draws the old model's lazy rows when the old model publishes")
    func aSwappedModelNeverDrawsTheOldModelsRows() async throws {
        try await checkASwappedModelNeverDrawsTheOldModelsRows()
    }

    @Test("A ProgramView handed a new model draws that model's lazy rows")
    func aNewModelInTheSameViewDrawsItsRows() async throws {
        try await checkANewModelInTheSameViewDrawsItsRows()
    }

    @Test("The first frame of a long List of ordinary rows builds its visible rows within a turn's step allowance and defers none")
    func theFirstFrameOfALongListDefersNoRow() async throws {
        try await checkTheFirstFrameOfALongListDefersNoRow()
    }

    @Test("A NavigationLink(value:) in a List row built on demand after a scroll pushes its destination")
    func aValueLinkInARowBuiltAfterAScrollPushesItsDestination() async throws {
        try await checkAValueLinkInARowBuiltAfterAScrollPushesItsDestination()
    }

    @Test("A List jumping between its first and last rows every 50 ms keeps the main thread responsive at the list cap and stops past it", arguments: [maximumLazyListRows, 100_000])
    func aListJumpingBetweenItsEndsKeepsTheMainThreadResponsive(rows: Int) async throws {
        try await checkAListJumpingBetweenItsEndsKeepsTheMainThreadResponsive(rows: rows)
    }

    @Test("A 10,000-row List whose rows defer on every turn keeps its content estimate within a percent of one whose rows never defer")
    func deferredListRowsKeepTheContentEstimate() async throws {
        try await checkDeferredListRowsKeepTheContentEstimate()
    }

    @Test("Scrolling a lazy list runs no batch, only the builds of the rows SwiftUI asks for")
    func scrollingRunsNoProgramCodeButRowBuilds() async throws {
        try await checkScrollingRunsNoProgramCodeButRowBuilds()
    }

    @Test("A task modifier starts with its view, ticks on the host clock and is cancelled when its view leaves")
    func aTaskModifierFollowsItsView() async throws {
        try await checkTaskModifierFollowsItsView()
    }

    @Test("A crowded navigation bar keeps its back button and toolbar items working and leaves the host window alone")
    func aCrowdedNavigationBarKeepsItsControls() async throws {
        try await checkCrowdedNavigationBar()
    }

    @Test("Switching tabs keeps each tab's state and runs onAppear and onDisappear as a swiftc build does")
    func switchingTabsKeepsEachTabsState() async throws {
        try await checkTabSwitchingKeepsState()
    }

    @Test("The search field in the navigation bar filters a list as the user types and leaves the host window alone")
    func theSearchFieldFiltersAsTheUserTypes() async throws {
        try await checkSearchFieldFilters()
    }

    @Test("Clicking a segment and a radio button of a Picker writes the tag of the row clicked")
    func clickingAPickerWritesTheTagOfTheRowClicked() async throws {
        try await checkPickerClicks()
    }

    @Test("Sheets, alerts, dialogs and popovers open inside the program, run their callbacks and leave the host window alone")
    func presentationsOpenInsideTheProgram() async throws {
        try await checkPresentationsInsideTheProgram()
    }

    @Test("A presentation covers the whole program even when the root view is small")
    func aPresentationCoversTheWholeProgram() async throws {
        try await checkPresentationCoversTheWholeProgram()
    }

    @Test(
        "Opening a presentation leaves the root view where a host that does not center placed it",
        .disabled("filling the proposed size moved content by a fraction of a point in rendered comparisons; see Docs/Pending.md")
    )
    func openingAPresentationLeavesTheRootInPlace() async throws {
        try await checkOpeningAPresentationLeavesTheRootInPlace()
    }

    @Test("Clicking rows of a List with a selection writes the id of the row clicked")
    func clickingRowsOfASelectionListWritesTheirIDs() async throws {
        try await checkListSelectionClicks()
    }

    @Test("Clicking rows of a List with a Set selection replaces the set with the row clicked")
    func clickingRowsOfAListWithASetSelection() async throws {
        try await checkListOfSeveralRowsClicks()
    }

    @Test("Selectable text with a Markdown link offers no context menu item that opens it")
    func selectableTextOffersNoLinkItems() async throws {
        try await checkSelectableTextOffersNoLinkItems()
    }

    @Test("A GeometryReader feedback loop through onChange rebuilds at most once a display frame, never stalls and still handles a press")
    func aGeometryLoopKeepsTheMainThreadFree() async throws {
        try await checkGeometryLoopKeepsTheMainThreadFree(togglingGeometryLoop)
    }

    @Test("A GeometryReader feedback loop whose size grows every rebuild is held to the same pace")
    func aGrowingGeometryLoopKeepsTheMainThreadFree() async throws {
        try await checkGeometryLoopKeepsTheMainThreadFree(growingGeometryLoop)
    }

    @Test(
        "onAppear inside a GeometryReader runs in the same order as in a swiftc build",
        .disabled("a reader's content is first built one turn after its siblings appear; see Docs/Pending.md")
    )
    func onAppearOrderAroundAGeometryReader() async throws {
        try await checkInteractiveProgram(Interaction(file: "../KnownDivergences/on-appear-order-around-a-geometry-reader.swift", steps: [.press(0)]))
    }

    @MainActor
    @Test(
        "Each state-driven destination program behaves the same with its bindings written as Binding(get:set:)",
        arguments: Interaction.all.filter { $0.file.hasPrefix("navigation-destination-") }
    )
    func stateDrivenDestinationsWithComputedBindings(interaction: Interaction) async throws {
        let source = try String(contentsOf: interaction.url, encoding: .utf8)
        let computed = source.replacing(/navigationDestination\((isPresented|item): \$(\w+)\)/) { match in
            "navigationDestination(\(match.output.1): Binding(get: { \(match.output.2) }, set: { \(match.output.2) = $0 }))"
        }
        guard computed != source else { return }
        let folder = ConformanceLayout.repositoryRoot.appending(path: ".build/computed-binding-programs")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try computed.write(to: folder.appending(path: interaction.file), atomically: true, encoding: .utf8)
        try await checkInteractiveProgram(Interaction(file: "../../.build/computed-binding-programs/\(interaction.file)", steps: interaction.steps))
    }

    @Test(
        "onChange in a pushed screen runs after onChange outside the stack, as in a swiftc build",
        .disabled("the contained stack draws pushed screens inside the stack's own hierarchy, where SwiftUI runs their change observers first; see Docs/Pending.md")
    )
    func changeObserversOfAPushedScreenRunAfterTheOnesOutside() async throws {
        try await checkInteractiveProgram(Interaction(file: "../KnownDivergences/change-observers-of-a-pushed-screen-run-first.swift", steps: [.press(0), .press(1)]))
    }

    @Test(
        "A ViewModifier's content hidden and shown again by a generic view starts with fresh state, as in a swiftc build",
        .disabled("a modifier's content is built once where the modifier is applied; see the accepted differences of erased generic views in AGENTS.md")
    )
    func modifierContentHiddenByAGenericView() async throws {
        try await checkInteractiveProgram(Interaction(file: "../KnownDivergences/modifier-content-hidden-by-a-generic-view.swift", steps: [.press(1), .press(0), .press(0)]))
    }

    @Test(
        "State of a view inside a container in a List row starts fresh after the row's cell is reused, as in a swiftc build",
        .disabled("accepted difference of lazy rows in AGENTS.md, by the owner's decision of 2026-11-30: a swiftc build drops the state of views below a List row's first container when the table or collection view reuses the row's cell and keeps only the row root's own state, while the engine keeps all of a row's state while its lease lives, as its eager path keeps it forever")
    )
    func listRowStateInsideAContainerAfterCellReuse() async throws {
        try await checkInteractiveProgram(Interaction(file: "../KnownDivergences/list-row-state-inside-a-container-after-cell-reuse.swift", steps: [.scroll(to: 1200), .scroll(to: 0)]))
    }

    @Test(
        "List rows whose ForEach closure captures a value with a custom == that reports a change keep every visited row, as in a swiftc build",
        .disabled("known difference recorded in Docs/Pending.md: SwiftUI compares a captured value whose type holds references and declares its own == with that ==, which the engine does not run while it reads the view tree, so it treats the capture as unchanged")
    )
    func listRowsCapturingACustomEquality() async throws {
        let down = (1...30).map { InteractionStep.scroll(to: Double($0) * 600) }
        let up = (24..<30).reversed().map { InteractionStep.scroll(to: Double($0) * 600) }
        try await checkInteractiveProgram(Interaction(file: "../KnownDivergences/list-rows-capture-a-custom-equality.swift", steps: [.press(0)] + down + up))
    }

    @Test(
        "List rows whose ForEach closure captures an object a parent body makes keep as many rows as a swiftc build, which does not run that body again for a child's update",
        .disabled("known difference recorded in Docs/Pending.md: the engine runs every body on each update, so a parent body that makes a new object bumps its rows' capture version when only a child changed, and the List keeps more visited rows")
    )
    func listRowsCapturingANewObjectMadeByAParentBody() async throws {
        let down = (1...30).map { InteractionStep.scroll(to: Double($0) * 600) }
        let up = (24..<30).reversed().map { InteractionStep.scroll(to: Double($0) * 600) }
        try await checkInteractiveProgram(
            Interaction(file: "../KnownDivergences/list-rows-capture-a-new-object-made-by-a-parent-body.swift", steps: [.press(0)] + down + up)
        )
    }

    @Test(
        "List rows whose ForEach closure captures a Color that changes keep every visited row, as in a swiftc build",
        .disabled("known difference recorded in Docs/Pending.md: SwiftUI compares a captured Color, Font or other SwiftUI value with its ==, and the engine, which holds those values as view nodes, treats them as unchanged")
    )
    func listRowsCapturingAChangingColor() async throws {
        let down = (1...30).map { InteractionStep.scroll(to: Double($0) * 600) }
        let up = (24..<30).reversed().map { InteractionStep.scroll(to: Double($0) * 600) }
        try await checkInteractiveProgram(Interaction(file: "../KnownDivergences/list-rows-capture-a-changing-color.swift", steps: [.press(0)] + down + up))
    }

    @Test(
        "Back from a screen pushed by a List link runs the rows' onAppear again and keeps the pressed row highlighted, as in a swiftc build",
        .disabled("known difference recorded in Docs/Pending.md: on macOS, Back from a screen a List link pushed runs no onAppear in the root's rows in the engine's contained stack, where a swiftc build runs it in every visible row, and the engine draws no selection highlight on the link row that pushed")
    )
    func backFromAListLinkOnMacOS() async throws {
        try await checkInteractiveProgram(Interaction(file: "../KnownDivergences/back-from-a-list-link-on-macos.swift", steps: [.press(2), .press(0)]))
    }

    @Test(
        "A lazy row keeps its state after 15 scroll steps of 600 points while every turn builds one row and defers the rest, as in a swiftc build",
        .disabled("accepted difference by the owner's decision of 2026-11-29: deferred rows add SwiftUI layout passes, and a lazy stack keeps offscreen rows for about 20 passes, so 47 rows stay leased at step 15 where a compiled program keeps 347 and row 0's state resets; see AGENTS.md, State and rendering")
    )
    func lazyRowStateAfterFifteenStepsOfDeferredRows() async throws {
        try await checkRowStateOutlivesForcedDeferral()
    }

    @Test("With every turn deferring rows, a lazy row keeps its state while its lease lives, fewer rows than a compiled program stay leased, and nothing leaks")
    func forcedDeferralKeepsStateWhileTheLeaseLives() async throws {
        try await checkForcedDeferralKeepsStateWhileTheLeaseLives()
    }

    @Test("Rows whose onAppear writes state stay leased as long as in a compiled build after 17 steps of 600 points", arguments: compiledLeaseCounts)
    func onAppearWritingRowsKeepTheCompiledLeases(_ expected: CompiledLeaseCount) async throws {
        try await checkOnAppearWritingRowsKeepTheCompiledLeases(expected)
    }

    @Test("Rows whose onAppear writes state keep the compiled leases in every bridge shape and with the typed chain budget spent", arguments: LazyRowBridgeCase.all)
    func onAppearWritingRowsKeepTheCompiledLeasesInEveryShape(_ bridge: LazyRowBridgeCase) async throws {
        for expected in compiledLeaseCounts {
            try await checkOnAppearWritingRowsKeepTheCompiledLeases(expected, shape: bridge.shape, ledger: bridge.ledger())
        }
    }

    @MainActor
    @Test("The lazy rows cache boundary programs match swiftc in every bridge shape and with the typed chain budget spent", arguments: LazyRowBridgeCase.all)
    func lazyRowCacheBoundaryMatchesSwiftcInEveryShape(_ bridge: LazyRowBridgeCase) async throws {
        for interaction in Interaction.all where interaction.file.hasPrefix("lazy-rows-state-cache-boundary") || interaction.file.hasPrefix("list-rows-state-cache-boundary")
            || interaction.file.hasPrefix("list-rows-capture") || interaction.file.hasPrefix("lazy-rows-capture") {
            try await checkInteractiveProgram(interaction, shape: bridge.shape, ledger: bridge.ledger())
        }
    }

    @MainActor
    @Test(
        "The edited lazy List cache boundary programs match swiftc in every bridge shape and with the typed chain budget spent",
        .disabled("Docs/Pending.md: outside the default typed children shape an edited lazy List keeps fewer rows than swiftc"),
        arguments: LazyRowBridgeCase.all
    )
    func editedListRowCacheBoundaryMatchesSwiftcInEveryShape(_ bridge: LazyRowBridgeCase) async throws {
        for interaction in Interaction.all where interaction.file.hasPrefix("list-rows-edited-state-cache-boundary") {
            try await checkInteractiveProgram(interaction, shape: bridge.shape, ledger: bridge.ledger())
        }
    }

    @Test("A lazy row's slot redraws when its row changes and not when only other parts of the tree change")
    func aLazyRowRedrawsOnlyWhenItsContentChanges() async throws {
        try await checkALazyRowRedrawsOnlyWhenItsContentChanges()
    }

    @Test("A lazy row that an onAppear changes, rendered in SwiftUI's pass, redraws only its own slot")
    func aLazyRowChangedByAnOnAppearRedrawsOnlyItsSlot() async throws {
        try await checkALazyRowChangedByAnOnAppearRedrawsOnlyItsSlot()
    }

    @Test("An in-pass delivery to one of two lazy sites reruns only that site's view")
    func anInPassDeliveryRerunsOnlyItsOwnLazySite() async throws {
        try await checkAnInPassDeliveryRerunsOnlyItsOwnLazySite()
    }

    @Test("A lazy site that leaves the tree is dropped from the deliveries")
    func aLazySiteThatLeavesTheTreeIsDropped() async throws {
        try await checkALazySiteThatLeavesTheTreeIsDropped()
    }

    @Test("Realized lazy rows follow a change of the design tokens")
    func lazyRowsFollowATokenChange() async throws {
        try await checkLazyRowsFollowATokenChange()
    }

    @Test(
        "Rows of a lazy stack with ten views before its lazy ForEach keep their state as long as in a swiftc build",
        .disabled("more than ten children draw through ChildViews, an index ForEach around the lazy rows; after the first descent both builds keep 288 rows, but after scrolling back and down again the swiftc build still keeps rows 39 to 46 where the engine shows them fresh; see Docs/Pending.md")
    )
    func lazyRowStateAfterTenSiblings() async throws {
        let down = { (count: Int) in (1...count).map { InteractionStep.scroll(to: Double($0) * 600) } }
        try await checkInteractiveProgram(Interaction(file: "../KnownDivergences/lazy-rows-state-cache-boundary-after-ten-siblings.swift", steps: down(15) + [.scroll(to: 0), .press(0)] + down(25) + [.scroll(to: 0)]))
    }

    @Test("A press renders right after its batch, and the onAppear writes of the update it causes render once, inside the pass SwiftUI runs next")
    func onAppearWritesOfOneUpdateRenderOnceInsideTheNextPass() async throws {
        try await checkOnAppearWritesOfOneUpdateRenderOnceInsideTheNextPass()
    }

    @Test("A click that arrives while the onAppear writes of an update rest runs after them, and the update renders once")
    func aClickDuringARestingUpdateRunsAfterIt() async throws {
        try await checkAClickDuringARestingUpdateRunsAfterIt()
    }

    @Test("Two tasks whose batches rest and never let the model's queue empty still render their updates")
    func unattendedBatchesThatNeverStopStillRender() async throws {
        try await checkUnattendedBatchesThatNeverStopStillRender()
    }

    @Test("A timer whose ticks arrive faster than their batches finish still renders its updates")
    func aTimerFasterThanItsBatchesStillRenders() async throws {
        try await checkATimerFasterThanItsBatchesStillRenders()
    }

    @Test("Network answers that arrive while another task's batches rest still render")
    func aNetworkAnswerDuringARestStillRenders() async throws {
        try await checkANetworkAnswerDuringARestStillRenders()
    }

    @Test("A task that never awaits shows only the values before and after its batch, as a swiftc build whose main thread it holds")
    func aTaskThatNeverAwaitsRendersWhenItsBatchEnds() async throws {
        try await checkATaskThatNeverAwaitsRendersWhenItsBatchEnds()
    }

    @Test("The lazy row revision table holds entries only for leased rows during a long scroll with onAppear writes")
    func rowRevisionsStayNearTheLiveLeases() async throws {
        try await checkRowRevisionsStayNearTheLiveLeases()
    }

    @Test("A lazy row scrolled into view while a render rests is built once the render ends")
    func aRowDeferredDuringARenderIsBuiltAfterIt() async throws {
        try await checkARowDeferredDuringARenderIsBuiltAfterIt()
    }

    @Test("A click during a resting update of an animated and a plain group shows the groups in order, once each")
    func aClickDuringARestingUpdateOfTwoGroupsKeepsTheirOrder() async throws {
        try await checkAClickDuringARestingUpdateOfTwoGroupsKeepsTheirOrder()
    }

    @Test(
        "A chain of onAppear writes runs in one frame, so onChange fires only twice, as in a swiftc build",
        .disabled("accepted difference by the owner's decision of 2026-11-29: a chain longer than one slice rests to keep the main thread free, so it spans frames and SwiftUI's two-per-frame onChange limit starts again; see AGENTS.md, State and rendering")
    )
    func anOnAppearChainRunsInOneFrame() async throws {
        try await checkInteractiveProgram(Interaction(file: "../KnownDivergences/on-appear-chain-spans-frames.swift", steps: [.press(0)]))
    }

    @Test("A jump to the last of 4,000 lazy rows of varying heights, drawn in a process of its own as the swiftc build is, lands where the swiftc build lands")
    func lazyRowJumpToTheLastRowInAFreshProcess() async throws {
        try await checkInteractiveProgramInItsOwnProcess(Interaction(file: "lazy-rows-scroll-to-the-last-row-with-varying-heights.swift", steps: [.press(0), .press(1), .press(2)]))
    }

    @Test(
        "A jump to the last of 4,000 lazy rows of varying heights lands where a swiftc build lands while the rows' onAppear writes state",
        .disabled("the rows settle exactly one pixel, half a point, lower than in the swiftc build after the jump to the last row, also since round 51 kept the lazy rows closure's captures stable; the same jump without the writes lands exactly; see Docs/Pending.md")
    )
    func lazyRowJumpWithOnAppearWrites() async throws {
        try await checkInteractiveProgram(Interaction(file: "lazy-rows-scroll-to-a-far-row-with-varying-heights.swift", steps: [.press(0), .press(1), .press(2)]))
    }

    @Test(
        "A CGFloat formatted with .number, which swiftc finds ambiguous, is rejected",
        .disabled("CGFloat is the engine's Double, so the resolver cannot tell the two apart; see Docs/Pending.md")
    )
    func cgFloatFormattedAsANumberIsRejected() async throws {
        let source = try String(contentsOf: ConformanceLayout.conformanceRoot.appending(path: "KnownDivergences/cgfloat-formatted-as-a-number.swift"), encoding: .utf8)
        #expect(try await NativeCompiler.swiftcAccepts(source: source) == false)
        #expect(runProgram(source: source).outcome.diagnostics != nil)
    }

    @Test("A short repeatForever size animation around a GeometryReader keeps running, as in a swiftc build")
    func aShortRepeatingSizeAnimationKeepsRunning() async throws {
        try await checkShortRepeatingSizeAnimationKeepsRunning()
    }

    @Test("An adaptive grid given room for more tracks than the limit stops with a typed failure instead of hanging", arguments: oversizedAdaptiveGrids)
    func anOversizedAdaptiveGridStops(grid: String) async throws {
        try await checkOversizedAdaptiveGridStops(grid)
    }

    @Test("An adaptive grid given room for exactly the limit of tracks keeps running")
    func anAdaptiveGridWithinTheLimitKeepsRunning() async throws {
        try await checkAdaptiveGridWithinTheLimitKeepsRunning()
    }

    @Test("A grouped Form draws its largest allowed size within the stall cap and stops beyond it")
    func groupedFormsStayWithinTheStallCap() async throws {
        try await checkGroupedFormsStayWithinTheStallCap()
    }

    @Test("AsyncImage loads through the program's policy and transport, and keeps its placeholder when refused")
    func asyncImageLoadsThroughTheProgramsPolicy() async throws {
        try await checkAsyncImageLoadsThroughTheProgramsPolicy()
    }

    @Test("A date picker writes its date and leaves the host window alone")
    func aDatePickerStaysInsideTheProgram() async throws {
        try await checkDatePickerStaysInsideTheProgram()
    }

    @Test("A ContentView timer ticks in a live window on the host clock, leaves the main thread free and stops when cancelled")
    func timersTickInALiveWindow() async throws {
        try await checkTimersTickInALiveWindow()
    }

    @Test("Timer, relative and offset date texts tick without blocking the main thread")
    func liveDateTextsTick() async throws {
        try await checkLiveDateTextsTickWithoutBlockingTheMainThread()
    }

    @Test("Date styles interpolated into titles tick without blocking the main thread")
    func interpolatedLiveDateTextsTick() async throws {
        try await checkInterpolatedLiveDateTextsTickWithoutBlockingTheMainThread()
    }

    @Test("A field cleared in the same batch as typing shows the cleared value")
    func aFieldClearedInTheSameBatchShowsTheClearedValue() async throws {
        try await checkFieldClearedInTheSameBatch()
    }

    @Test("A toggle click runs its write inside the click and SwiftUI's next pass renders it once", arguments: [toggledTextProgram, toggledThroughAComputedBindingProgram])
    func aToggleClickRunsInsideTheClickAndRendersInThePass(source: String) async throws {
        try await checkAToggleClickRunsInsideTheClickAndRendersInThePass(source: source)
    }

    @Test("A write and an action that arrive in one event are one update, rendered once after the action")
    func aWriteAndAnActionOfOneEventAreOneUpdate() async throws {
        try await checkAWriteAndAnActionOfOneEventAreOneUpdate()
    }

    @Test("A toggle click and typing, through a state binding and a computed one, publish outside SwiftUI's view updates")
    func writesPublishOutsideViewUpdates() async throws {
        try await checkWritesPublishOutsideViewUpdates()
    }

    @MainActor
    @Test("A step that stays busy past its limit has no timing")
    func aStepThatStaysBusyHasNoTiming() async throws {
        let benchmark = try String(contentsOf: ConformanceLayout.repositoryRoot.appending(path: "Benchmarks/ui-long-action.swift"), encoding: .utf8)
        let probeCount = 3_000_000
        let probeCall = "spin(3_000_000)"
        #expect(benchmark.contains(probeCall))
        let probeTime = try #require(await pressTime(of: benchmark))
        let scaled = Int(Double(probeCount) * (Duration.milliseconds(300) / max(probeTime, .milliseconds(1))))
        let count = min(max(scaled, probeCount), busyStepSpinCeiling)
        let source = benchmark.replacingOccurrences(of: probeCall, with: "spin(\(count))")
        guard case .compiled(let compiled) = compileProgram(source: source), let live = LiveProgram(compiled) else {
            Issue.record("engine did not produce a view")
            return
        }
        let before = live.image()
        let timing = await live.measure(.press(0), limit: .milliseconds(30))
        #expect(timing == nil, "spinning \(count) times after a probe press of \(probeTime)")
        #expect(await live.waitUntilIdle(limit: .seconds(60)))
        #expect(live.image() != before, "the press never ran")
        #expect(await live.finish() == LeakReport(liveObjects: 0, liveBytes: 0))
    }

    @Test("paperplane time fails on a step that changes nothing")
    func duiTimeFailsOnAStepThatChangesNothing() async throws {
        try await checkDuiTimeFails(source: buttonThatChangesNothing, steps: "[0]", message: "changed nothing")
    }
}

@MainActor
func checkInteractiveProgram(_ interaction: Interaction, shape: BridgeShape = .processDefault, ledger: TypedChainLedger? = nil) async throws {
    let source = try String(contentsOf: interaction.url, encoding: .utf8)
    try ClockReading.refuse(source)
    let fixture = ConformanceLayout.capabilityFixture(for: "Interactive/\(interaction.file)")
    let binary = try await NativeCompiler.compiledInteractive(source: source, steps: interaction.steps, animates: interaction.animates, fixture: fixture.cacheLabel)
    let native = try await NativeRuns.result(of: binary, writing: nil, environment: CapabilityStub.environment(fixture: fixture))
    let directory = native.directory
    #expect(native.exit == .exited(0), "swiftc build ended with \(native.exit)")

    guard case .compiled(let compiled) = try PackageFixtures.compile(source: source) else {
        Issue.record("engine rejected the program: \(try PackageFixtures.run(source: source).outcome.summary)")
        return
    }
    guard let live = LiveProgram(
        compiled, animates: interaction.animates, showsNavigationBars: false, capabilities: CapabilityStub.access(fixture: fixture), bridgeShape: shape,
        typedChainLedger: ledger, lazyRowLimits: .stepsOnly
    ) else {
        Issue.record("engine did not produce a view")
        return
    }
    let model = live.model
    #expect(await live.waitUntilIdle(limit: mainActorWaitLimit))
    var images = [live.image()]
    var samples: [[Data?]] = []
    for step in interaction.steps {
        if case .toggle(_, let value) = step, let before = live.controlTree.flatMap({ boundValue(after: step, in: $0) }) {
            #expect(!before, "step \(step) already had the value \(value)")
        }
        if interaction.animates {
            guard let clicked = live.performTimed(step) else {
                Issue.record("step \(step) found no control")
                break
            }
            samples.append(await live.animationSamples(after: clicked))
        } else {
            #expect(live.perform(step), "step \(step) found no control")
        }
        #expect(await live.waitUntilIdle(limit: mainActorWaitLimit))
        if let reached = live.controlTree.flatMap({ boundValue(after: step, in: $0) }) {
            #expect(reached, "step \(step) did not reach its value")
        }
        images.append(live.image())
    }
    for (index, image) in images.enumerated() {
        let expected = try? Data(contentsOf: directory.appending(path: "\(index).png"))
        #expect(expected != nil && image == expected, "image \(index) differs, saved in \(savedInteractiveMismatch(interaction.file, step: index, native: expected, engine: image))")
    }
    #expect(Set(images.compactMap { $0 }).count > 1, "the steps changed nothing")
    var sawMotion = samples.isEmpty
    for (step, stepSamples) in samples.enumerated() {
        for (sample, image) in stepSamples.enumerated() {
            let expected = try? Data(contentsOf: directory.appending(path: "\(step + 1)-sample\(sample).png"))
            let settled = images.indices.contains(step + 1) ? images[step + 1] : nil
            let engineRows = AnimatedRows.differing(image, from: settled)
            let nativeRows = AnimatedRows.differing(expected, from: try? Data(contentsOf: directory.appending(path: "\(step + 1).png")))
            #expect(engineRows == nativeRows, "after step \(step + 1), sample \(sample) at \(animationSampleSeconds[sample]) s: engine rows still moving \(AnimatedRows.describe(engineRows)), swiftc rows \(AnimatedRows.describe(nativeRows))")
            sawMotion = sawMotion || nativeRows?.isEmpty == false
        }
    }
    #expect(sawMotion, "no sample of the swiftc build caught an animation in progress")
    #expect(live.session.failure == nil, "the engine stopped: \(String(describing: live.session.failure))")
    expectTypedChainCountUnderTheTestLimit()
    #if DEBUG
    #expect(model.slotRootTypeChanges.isEmpty, "a slot's root type changed between renders: \(model.slotRootTypeChanges)")
    #endif
    live.closeWindow()
    #expect(await live.waitUntilIdle(limit: mainActorWaitLimit))
    let engineOutput = live.session.takeOutput()
    let nativeOutput = withoutFrameworkLogs(native.stdout)
    #expect(Data(engineOutput.utf8) == nativeOutput, "engine printed:\n\(engineOutput)\nswiftc printed:\n\(String(decoding: nativeOutput, as: UTF8.self))")
    #expect(await live.finish() == LeakReport(liveObjects: 0, liveBytes: 0))
}

@MainActor
func checkInteractiveProgramInItsOwnProcess(_ interaction: Interaction) async throws {
    let json = String(decoding: try JSONEncoder().encode(interaction.steps), as: UTF8.self)
    let source = try String(contentsOf: interaction.url, encoding: .utf8)
    try ClockReading.refuse(source)
    let binary = try await NativeCompiler.compiledInteractive(source: source, steps: interaction.steps, animates: false, fixture: nil)
    let native = try await NativeRuns.result(of: binary, writing: nil, environment: CapabilityStub.environment(fixture: ProgramCapabilityFixture()))
    #expect(native.exit == .exited(0), "swiftc build ended with \(native.exit)")
    let directory = FileManager.default.temporaryDirectory.appending(path: "paperplane-steps-\(UUID().uuidString)")
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: directory) }
    let engine = try await ProcessRunner.run(executable: paperplaneExecutable, arguments: ["steps", interaction.url.path, json, directory.path], timeout: 120)
    #expect(engine.exit == .exited(0), "paperplane steps ended with \(engine.exit): \(engine.stderrText)")
    for index in 0...interaction.steps.count {
        let expected = try? Data(contentsOf: native.directory.appending(path: "\(index).png"))
        let image = try? Data(contentsOf: directory.appending(path: "\(index).png"))
        #expect(expected != nil && image == expected, "image \(index) differs, saved in \(savedInteractiveMismatch(interaction.file, step: index, native: expected, engine: image))")
    }
    let engineImages = (0...interaction.steps.count).compactMap { try? Data(contentsOf: directory.appending(path: "\($0).png")) }
    #expect(Set(engineImages).count > 1, "the steps changed nothing")
    #expect(engine.stdout == withoutFrameworkLogs(native.stdout), "engine printed:\n\(String(decoding: engine.stdout, as: UTF8.self))\nswiftc printed:\n\(String(decoding: native.stdout, as: UTF8.self))")
}

private func xcrunSDKPath() throws -> String {
    let output = try ProcessRunner.runBlocking(
        executable: NativeCompiler.swiftcExecutable,
        arguments: ["--sdk", "macosx", "--show-sdk-path"],
        timeout: 60
    )
    return String(decoding: output.stdout, as: UTF8.self).trimmingCharacters(in: .whitespacesAndNewlines)
}

private let extremeNumbers: [ViewArgument] = [
    .double(-1), .double(0), .double(0.001), .double(1e-300), .double(-1e9), .double(1e9),
]
private let extremeIntegers: [ViewArgument] = [.int(-1), .int(0), .int(1_000_000_000), .int(-1_000_000_000)]
private let extremePlottables: [ViewArgument] = [
    .double(-1e9), .double(1e9), .double(1e-300), .double(0), .int(1_000_000_000), .int(-1_000_000_000),
    .string(""), .string(String(repeating: "w", count: 2_000)),
]
private let extremeDateSeconds: [Double] = [-1e12, 1e12, Date.distantPast.timeIntervalSinceReferenceDate, Date.distantFuture.timeIntervalSinceReferenceDate, 0]
private let extremeDatePlottables: [ViewArgument] = extremeDateSeconds.map { datePlotted($0, unit: -1) }
    + chartDateUnitNames.indices.map { datePlotted($0.isMultiple(of: 2) ? 1e12 : -1e12, unit: $0) }
private let datePlottablesPerParameter = 2

private func rotatedDatePlottables(_ sweptParameters: inout Int) -> [ViewArgument] {
    let first = sweptParameters * datePlottablesPerParameter
    sweptParameters += 1
    return (first..<first + datePlottablesPerParameter).map { extremeDatePlottables[$0 % extremeDatePlottables.count] }
}

private let drawsPerChartNumber = 2
private let chartOnlyValueTypes: Set<String> = ["MarkDimension"]
private let animationValueTypes: Set<String> = ["Animation", "AnyTransition", "ContentTransition"]

private func closedRange(_ lower: ViewArgument, _ upper: ViewArgument) -> ViewArgument {
    .view(ViewNode(api: closedRangeViewAPI, arguments: [lower, upper]))
}

private let extremeDoubleRanges: [ViewArgument] = [
    closedRange(.double(0), .double(0)), closedRange(.double(-1e9), .double(1e9)), closedRange(.double(1e9), .double(1e9)),
    closedRange(.double(-1e9), .double(-1e9)), closedRange(.double(0), .double(1e-300)),
]

private let extremeIntegerRanges: [ViewArgument] = [
    closedRange(.int(0), .int(0)), closedRange(.int(-1_000_000_000), .int(1_000_000_000)),
    closedRange(.int(1_000_000_000), .int(1_000_000_000)), closedRange(.int(-1_000_000_000), .int(-1_000_000_000)),
]

private struct SweepStyle {
    let flag: Bool
    let fillsDefaults: Bool
}

private let sweepStyles = [
    SweepStyle(flag: true, fillsDefaults: true),
    SweepStyle(flag: false, fillsDefaults: true),
    SweepStyle(flag: true, fillsDefaults: false),
]

private struct SweepLabels {
    let view: ViewNode
    let mark: ViewNode
    var chart: ViewNode? = nil
    var shape: ViewNode? = nil
    var image: ViewNode? = nil
    var gridItem: ViewNode? = nil
}

private func axis(_ x: ViewArgument, _ y: ViewArgument, _ z: ViewArgument) -> ViewArgument {
    .view(ViewNode(api: -18, arguments: [x, y, z]))
}

private let extremeAxes: [ViewArgument] = extremeNumbers.flatMap { number in
    [axis(number, .double(0), .double(0)), axis(.double(1), number, number)]
} + [axis(.double(0), .double(0), .double(0))]

private func plotted(_ value: ViewArgument) -> ViewArgument {
    .view(ViewNode(api: -6, arguments: [.int(0), .string("a"), value]))
}

private func datePlotted(_ seconds: Double, unit: Int) -> ViewArgument {
    .view(ViewNode(api: datePlottableViewAPI, arguments: [.int(0), .string("a"), .double(seconds), .int(unit)]))
}

private func argument(for parameter: APIParameter, label: SweepLabels, style: SweepStyle) -> ViewArgument? {
    let isBuilder = parameter.kind == .viewBuilder || parameter.kind == .chartBuilder
    if parameter.defaultText != nil, !style.fillsDefaults, !isBuilder { return nil }
    return switch parameter.kind {
    case .double, .cgFloat: .double(1)
    case .int, .value, .styleValue: .int(1)
    case .action: .action(0)
    case .bool: .bool(style.flag)
    case .boolBinding: .boolBinding(0, style.flag)
    case .stringBinding: .stringBinding(0, "a")
    case .intBinding: .intBinding(0, 1)
    case .doubleBinding: .doubleBinding(0, 1)
    case .intRange: closedRange(.int(0), .int(2))
    case .doubleRange: closedRange(.double(0), .double(2))
    case .axis: axis(.double(0), .double(1), .double(0))
    case .string, .localizedKey, .localizedResource: .string("a")
    case .viewBuilder: .views([label.view])
    case .chartBuilder: .views([label.mark])
    case .plottable: plotted(.double(1))
    case .shape, .insettableShape: label.shape.map { .view($0) }
    case .viewValue: .view(label.view)
    case .valueArray where parameter.valueType == "GridItem": label.gridItem.map { .views([$0, $0]) }
    case .valueArray: .views([ViewNode(api: -11, arguments: [.int(1)]), ViewNode(api: -11, arguments: [.int(2)])])
    case .unsupportedConcrete, .unsupportedGeneric, .unsupportedBuilder, .unsupportedRange: nil
    }
}

private func node(
    _ index: Int,
    _ entry: APIEntry,
    label: SweepLabels,
    replacing target: Int,
    with value: ViewArgument?,
    style: SweepStyle = sweepStyles[0]
) -> ViewNode {
    let sweptGroup = entry.parameters.indices.contains(target) ? entry.parameters[target].group : nil
    let parameters = entry.parameters.enumerated().map { offset, parameter -> ViewArgument? in
        if offset == target { return value }
        if let sweptGroup, parameter.group == sweptGroup, case .view(let swept)? = value {
            if swept.api == datePlottableViewAPI { return datePlotted(0, unit: swept.int(3) ?? -1) }
            switch swept.arguments.last ?? nil {
            case .int?: return plotted(.int(1))
            case .string?: return plotted(.string("a"))
            default: break
            }
        }
        if let ordered = orderedNumberParameters["\(entry.owner).\(entry.name)"], entry.parameters.indices.contains(target),
           let swept = entry.parameters[target].label, ordered.contains(swept), let label = parameter.label, ordered.contains(label) {
            return value
        }
        return argument(for: parameter, label: label, style: style)
    }
    let isChartsViewModifier = entry.module == "Charts" && entry.result == .view && !entry.isInitializer
    let isShapeMethod = shapeProtocols.contains(entry.owner)
    let isImageMethod = entry.result == .image && !entry.isInitializer
    let receiver = entry.result == .chartContent ? label.mark : isChartsViewModifier ? (label.chart ?? label.view)
        : isShapeMethod ? (label.shape ?? label.view) : isImageMethod ? (label.image ?? label.view) : label.view
    if entry.result == .value {
        return ViewNode(api: index, arguments: (entry.hasReceiver ? [.int(1)] : []) + parameters)
    }
    return ViewNode(api: index, arguments: (entry.isInitializer || entry.isStaticMember ? [] : [.view(receiver)]) + parameters)
}

struct SweepRecord {
    private static let sources = ["Sources/EngineSwiftUI", "Sources/EngineVM", "Sources/EngineBytecode", "Sources/BindingGenerator", "Tests/ConformanceTests/ConformanceTests.swift"]
    private let marker: URL

    init(sdk: String) {
        var hash = SHA256()
        hash.update(data: Data("\(sdk)\n\(ProcessInfo.processInfo.operatingSystemVersionString)\n".utf8))
        for path in Self.swiftFiles() {
            hash.update(data: Data(path.utf8))
            hash.update(data: (try? Data(contentsOf: ConformanceLayout.repositoryRoot.appending(path: path))) ?? Data())
        }
        let name = hash.finalize().map { String(format: "%02x", $0) }.joined()
        marker = NativeCompiler.cacheRoot.appending(path: "sweep-passed-\(name)")
    }

    private static func swiftFiles() -> [String] {
        sources.flatMap { source -> [String] in
            guard !source.hasSuffix(".swift") else { return [source] }
            let directory = ConformanceLayout.repositoryRoot.appending(path: source)
            let found = FileManager.default.enumerator(at: directory, includingPropertiesForKeys: nil)?.compactMap { $0 as? URL } ?? []
            return found.filter { $0.pathExtension == "swift" }.map { source + String($0.path.dropFirst(directory.path.count)) }
        }.sorted()
    }

    var hasPassedForTheseSources: Bool {
        ProcessInfo.processInfo.environment["PAPER_PLANE_FULL_SWEEP"] == nil && FileManager.default.fileExists(atPath: marker.path)
    }

    func markPassed() {
        try? FileManager.default.createDirectory(at: NativeCompiler.cacheRoot, withIntermediateDirectories: true)
        FileManager.default.createFile(atPath: marker.path, contents: Data())
    }
}

@MainActor
@Test("Every generated API with a number survives extreme values")
func everyGeneratedAPISurvivesExtremeNumbers() throws {
    let record = SweepRecord(sdk: try xcrunSDKPath())
    guard !record.hasPassedForTheseSources else { return }
    if try sweepDrawsEveryAPIWithExtremeNumbers() {
        record.markPassed()
    }
}

@MainActor
private func sweepDrawsEveryAPIWithExtremeNumbers() throws -> Bool {
    var everythingDrew = true
    var remainingDraws = maximumSweepDraws
    let sdk = try xcrunSDKPath()
    var reader = InterfaceReader()
    reader.read(frameworkInterfaces(sdk: sdk).compactMap { try? String(contentsOfFile: $0, encoding: .utf8) }, modules: bindingFrameworks)
    let entries = reader.entries
    let verbatim = try #require(entries.firstIndex { $0.owner == "Text" && $0.parameters.first?.label == "verbatim" })
    let gridIndex = try #require(entries.firstIndex { $0.owner == "Grid" && $0.isCallable })
    let rowIndex = try #require(entries.firstIndex { $0.owner == "GridRow" && $0.isCallable })
    let chartIndex = try #require(entries.firstIndex { $0.owner == "Chart" && $0.isCallable })
    let pointIndex = try #require(entries.firstIndex { entry in
        entry.owner == "PointMark" && entry.isCallable && entry.parameters.map(\.label) == ["x", "y"]
    })
    let text = ViewNode(api: verbatim, arguments: [.string("a")])
    let point = ViewNode(api: pointIndex, arguments: [plotted(.double(1)), plotted(.double(2))])
    func wrapped(_ content: ViewNode, in container: Int) -> ViewNode {
        node(container, entries[container], label: SweepLabels(view: content, mark: content), replacing: -1, with: nil)
    }
    func mark(_ owner: String) throws -> ViewNode {
        let index = try #require(entries.firstIndex { entry in
            entry.owner == owner && entry.isCallable && Array(entry.parameters.map(\.label).prefix(2)) == ["x", "y"]
        })
        return node(index, entries[index], label: SweepLabels(view: text, mark: point), replacing: -1, with: nil)
    }
    let marks = [point, try mark("BarMark"), try mark("LineMark")]
    let circleIndex = try #require(entries.firstIndex { $0.owner == "Circle" && $0.isInitializer && $0.isCallable })
    let symbolIndex = try #require(entries.firstIndex { entry in
        entry.owner == "Image" && entry.isCallable && entry.parameters.map(\.label) == ["systemName"]
    })
    let symbol = ViewNode(api: symbolIndex, arguments: [.string("star")])
    let label = SweepLabels(
        view: text,
        mark: point,
        chart: wrapped(point, in: chartIndex),
        shape: ViewNode(api: circleIndex, arguments: []),
        image: symbol,
        gridItem: entries.firstIndex { $0.owner == "GridItem" && $0.isInitializer && $0.isCallable }.map { ViewNode(api: $0, arguments: []) }
    )
    var sweptValues = 0
    var sweptDateParameters = 0
    func grid(_ content: ViewNode) -> ViewNode {
        wrapped(wrapped(content, in: rowIndex), in: gridIndex)
    }
    var carriers: [String: (index: Int, position: Int)] = [:]
    let visibleCarriers = ["foregroundColor", "rotationEffect", "font"]
    let orderedEntries = entries.enumerated().sorted { first, second in
        (visibleCarriers.firstIndex(of: first.element.name) ?? visibleCarriers.count, first.offset)
            < (visibleCarriers.firstIndex(of: second.element.name) ?? visibleCarriers.count, second.offset)
    }
    for (index, entry) in orderedEntries where entry.isCallable && entry.result == .view && entry.owner == "View" {
        for (position, parameter) in entry.parameters.enumerated() {
            if let type = parameter.valueType, carriers[type] == nil {
                carriers[type] = (index, position)
            }
        }
    }
    func carried(_ value: ViewNode, of type: String, depth: Int = 0) throws -> ViewNode {
        if let carrier = carriers[type] {
            return node(carrier.index, entries[carrier.index], label: label, replacing: carrier.position, with: .view(value))
        }
        if let (index, entry) = entries.enumerated().first(where: { $0.element.isCallable && $0.element.result == .view && $0.element.isInitializer
            && $0.element.parameters.contains { $0.kind == .valueArray && $0.valueType == type } }),
           let position = entry.parameters.firstIndex(where: { $0.kind == .valueArray && $0.valueType == type }) {
            return node(index, entry, label: label, replacing: position, with: .views([value]))
        }
        if depth < 3, let (index, entry) = entries.enumerated().first(where: { $0.element.isCallable && $0.element.result == .value
            && $0.element.valueType != type && $0.element.parameters.contains { $0.kind == .value && $0.valueType == type } }),
           let position = entry.parameters.firstIndex(where: { $0.kind == .value && $0.valueType == type }), let outer = entry.valueType {
            let wrapped = node(index, entry, label: label, replacing: position, with: .view(value))
            return try carried(wrapped, of: outer, depth: depth + 1)
        }
        if let (index, entry) = entries.enumerated().first(where: { $0.element.isCallable && $0.element.result == .chartContent && $0.element.isInitializer
            && $0.element.parameters.contains { $0.kind == .value && $0.valueType == type } }),
           let position = entry.parameters.firstIndex(where: { $0.kind == .value && $0.valueType == type }) {
            return wrapped(node(index, entry, label: label, replacing: position, with: .view(value)), in: chartIndex)
        }
        Issue.record("no view modifier, container or chart mark takes a \(type)")
        throw CarrierMissing()
    }
    func drawable(_ swept: ViewNode, _ entry: APIEntry) throws -> ViewNode {
        if entry.result == .value {
            let type = entry.valueType ?? entry.owner
            let isStyle = type != "Color" && reader.shapeStyleConformers.contains(type)
            return try carried(swept, of: isStyle ? "AnyShapeStyleValue" : type)
        }
        return entry.result == .chartContent ? wrapped(swept, in: chartIndex) : swept
    }
    for (index, entry) in entries.enumerated() where entry.isCallable {
        for (position, parameter) in entry.parameters.enumerated() {
            let isControlParameter = parameter.kind.isBinding || parameter.kind == .intRange || parameter.kind == .doubleRange
            let values: [ViewArgument]
            switch parameter.kind {
            case .double, .cgFloat: values = extremeNumbers
            case .int: values = extremeIntegers
            case .doubleBinding: values = extremeNumbers.compactMap { if case .double(let number) = $0 { .doubleBinding(0, number) } else { nil } }
            case .intBinding: values = extremeIntegers.compactMap { if case .int(let number) = $0 { .intBinding(0, number) } else { nil } }
            case .doubleRange: values = extremeDoubleRanges
            case .axis: values = extremeAxes
            case .intRange: values = extremeIntegerRanges
            case .value:
                let names = reader.values[parameter.valueType ?? ""] ?? []
                values = sampledValues(names) + (reader.optionSetTypes.contains(parameter.valueType ?? "") ? optionSets(of: names) : [])
            case .styleValue: values = (reader.styleValues[parameter.valueType ?? ""] ?? []).indices.map { .int($0) }
            case .plottable:
                values = extremePlottables.map(plotted) + (parameter.acceptsDates ? rotatedDatePlottables(&sweptDateParameters) : [])
            default: values = []
            }
            for value in values {
                let isAnimationValue = entry.result == .value && animationValueTypes.contains(entry.valueType ?? "")
                let isSampled = parameter.kind == .value || parameter.kind == .styleValue || parameter.kind == .plottable || isAnimationValue
                let isChart = entry.result == .chartContent || chartOnlyValueTypes.contains(entry.valueType ?? "")
                let styles = isControlParameter ? [sweepStyles[0]] : sweepStyles
                let cost = isSampled ? drawsPerValue : isChart ? drawsPerChartNumber : drawsPerNumberStyle * styles.count
                guard remainingDraws >= cost else {
                    Issue.record("the sweep ran out of draws at \(entry.owner).\(entry.name), after \(maximumSweepDraws - remainingDraws)")
                    return false
                }
                remainingDraws -= cost
                if isSampled {
                    try autoreleasepool {
                        let swept = try drawable(node(index, entry, label: label, replacing: position, with: value), entry)
                        let image = snapshotPNG(of: InterpretedView(node: swept), inFixedSize: CGSize(width: 100, height: 100))
                        #expect(image != nil, "\(entry.owner).\(entry.name) drew nothing")
                        everythingDrew = everythingDrew && image != nil
                    }
                    continue
                }
                if isChart {
                    sweptValues += 1
                    let rotated = SweepLabels(view: text, mark: marks[sweptValues % marks.count], chart: label.chart, shape: label.shape, image: label.image, gridItem: label.gridItem)
                    try autoreleasepool {
                        let swept = try drawable(node(index, entry, label: rotated, replacing: position, with: value), entry)
                        _ = snapshotPNG(of: InterpretedView(node: swept))
                        let image = snapshotPNG(of: InterpretedView(node: swept), inFixedSize: CGSize(width: 400, height: 400))
                        #expect(image != nil, "\(entry.owner).\(entry.name) drew nothing")
                        everythingDrew = everythingDrew && image != nil
                    }
                    continue
                }
                for style in styles {
                    try autoreleasepool {
                        let swept = try drawable(node(index, entry, label: label, replacing: position, with: value, style: style), entry)
                        _ = snapshotPNG(of: InterpretedView(node: swept))
                        let fixedSize = CGSize(width: 400, height: 400)
                        let alone = snapshotPNG(of: InterpretedView(node: swept), inFixedSize: fixedSize)
                        let inGrid = snapshotPNG(of: InterpretedView(node: grid(swept)), inFixedSize: fixedSize)
                        #expect(alone != nil && inGrid != nil, "\(entry.owner).\(entry.name) drew nothing")
                        everythingDrew = everythingDrew && alone != nil && inGrid != nil
                    }
                }
            }
        }
    }
    print("the sweep used \(maximumSweepDraws - remainingDraws) of \(maximumSweepDraws) draws")
    return everythingDrew
}

private struct CarrierMissing: Error {}

private struct LinkProbe: View {
    @Environment(\.openURL) private var openURL

    var body: some View {
        let _ = openURL(URL(string: "https://example.com")!)
        Text("probe")
    }
}

@MainActor
@Test("Trees near the limits draw", arguments: [
    """
    struct Nest: View {
        let depth: Int

        var body: some View {
            if depth > 0 {
                Nest(depth: depth - 1).padding(1)
            } else {
                Text("end")
            }
        }
    }

    struct ContentView: View {
        var body: some View { Nest(depth: 60) }
    }
    """,
    """
    struct Wide: View {
        let n: Int

        var body: some View {
            if n > 0 {
                VStack {
                    Wide(n: n - 1)
                    Wide(n: n - 1)
                }
            } else {
                Text("x")
            }
        }
    }

    struct ContentView: View {
        var body: some View { Wide(n: 12) }
    }
    """,
])
func treesNearTheLimitsDraw(program: String) throws {
    guard case .compiled(let compiled) = compileProgram(source: "import SwiftUI\n" + program),
          case .rendered(let view) = evaluateRootView(compiled).outcome else {
        Issue.record("engine did not produce a view")
        return
    }
    #expect(snapshotPNG(of: InterpretedView(node: view), inFixedSize: CGSize(width: 400, height: 400)) != nil)
}

@MainActor
@Test("Controls nested in controls draw", arguments: [
    "Button(action: { }) { Toggle(\"a\", isOn: $on) }",
    "Toggle(isOn: $on) { Button(\"b\") { } }",
    "Toggle(isOn: $on) { Toggle(\"c\", isOn: $on) }",
    "Button(action: { }) { TextField(\"a\", text: $text) }",
    "TextField(text: $text) { Button(\"b\") { } }",
    "Toggle(isOn: $on) { TextField(\"a\", text: $text) }",
    "Menu(content: { Toggle(\"a\", isOn: $on) }, label: { Text(\"m\") })",
    "Menu(content: { TextField(\"a\", text: $text) }, label: { Text(\"m\") })",
    "Toggle(isOn: $on) { Menu(content: { Text(\"a\") }, label: { Text(\"m\") }) }",
])
func controlsNestedInControlsDraw(expression: String) throws {
    let source = """
    import SwiftUI

    struct ContentView: View {
        @State private var on = false
        @State private var text = ""

        var body: some View {
            \(expression)
        }
    }
    """
    guard case .compiled(let compiled) = compileProgram(source: source),
          case .rendered(let view) = evaluateRootView(compiled).outcome else {
        Issue.record("engine did not produce a view")
        return
    }
    #expect(snapshotPNG(of: InterpretedView(node: view)) != nil)
}

@MainActor
@Test("An event that arrives during a long action runs after it")
func anEventDuringALongActionRunsAfterIt() async throws {
    let source = """
    import SwiftUI

    struct ContentView: View {
        @State private var log = ""

        var body: some View {
            VStack {
                Button("Slow") {
                    var i = 0
                    while i < 6000000 { i += 1 }
                    log += "s"
                    print("slow")
                }
                Button("Fast") {
                    log += "f"
                    print("fast")
                }
                Text(log)
            }
        }
    }
    """
    guard case .compiled(let compiled) = compileProgram(source: source) else {
        Issue.record("program was rejected")
        return
    }
    let session = ProgramSession(compiled)
    guard case .rendered(let first) = session.outcome,
          let slow = EngineControls.actionID(at: 0, in: first), let fast = EngineControls.actionID(at: 1, in: first) else {
        Issue.record("engine did not produce a view")
        return
    }
    let model = ProgramModel(node: first) { events in
        if case .rendered(let view) = await session.handle(events) { return view }
        return nil
    }
    model.perform(slow)
    try await Task.sleep(for: .milliseconds(30))
    #expect(!model.isIdle)
    model.perform(fast)
    #expect(await waitUntilIdle(model))
    #expect(session.takeOutput() == "slow\nfast\n")
    #expect(model.node != first)
    #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
}

@MainActor
@Test("A pending binding value shows until the view catches up")
func aPendingBindingValueShowsUntilTheViewCatchesUp() async throws {
    let source = """
    import SwiftUI

    func spin() -> Int {
        var i = 0
        while i < 6000000 { i += 1 }
        return i
    }

    struct ContentView: View {
        @State private var name = ""

        var body: some View {
            VStack {
                TextField("Name", text: $name)
                Text("\\(spin())")
            }
        }
    }
    """
    guard case .compiled(let compiled) = compileProgram(source: source) else {
        Issue.record("program was rejected")
        return
    }
    let session = ProgramSession(compiled)
    guard case .rendered(let first) = session.outcome, let field = EngineControls.binding(at: 0, in: first) else {
        Issue.record("engine did not produce a view")
        return
    }
    let model = ProgramModel(node: first) { events in
        if case .rendered(let view) = await session.handle(events) { return view }
        return nil
    }
    let context = RenderContext(design: DesignTokens(), owner: RenderOwner(), perform: { _ in }, write: { model.write($0, $1) }, pendingValue: { model.pendingValue($0) })
    let (fieldNode, fieldIndex) = try #require(nodeHoldingStringBinding(first))
    let text = try #require(context.stringBinding(fieldNode, fieldIndex))
    text.wrappedValue = "a"
    try await Task.sleep(for: .milliseconds(20))
    #expect(!model.isIdle)
    text.wrappedValue = "ab"
    #expect(text.wrappedValue == "ab")
    #expect(await waitUntilIdle(model))
    #expect(model.pendingValue(field.id) == nil)
    #expect(model.node.flatMap(firstStringBindingValue) == "ab")
    #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
}

@Test("Two controls bound to the same state are separate steps")
func twoControlsOnOneStateAreSeparateSteps() throws {
    let source = """
    import SwiftUI

    struct ContentView: View {
        @State private var isOn = false
        @State private var name = ""

        var body: some View {
            VStack {
                Toggle("A", isOn: $isOn)
                Toggle("B", isOn: $isOn)
                TextField("Name", text: $name)
            }
        }
    }
    """
    guard case .compiled(let compiled) = compileProgram(source: source),
          case .rendered(let view) = evaluateRootView(compiled).outcome else {
        Issue.record("engine did not produce a view")
        return
    }
    let first = EngineControls.key(for: .toggle(0, to: true), in: view)
    let second = EngineControls.key(for: .toggle(1, to: true), in: view)
    #expect(first != nil)
    #expect(second != nil)
    #expect(first != second)
    #expect(EngineControls.key(for: .type(2, text: "a"), in: view) != nil)
}

@MainActor
@Test("Bridge bindings read the node and write back their id")
func bridgeBindingsReadAndWrite() {
    var writes: [String] = []
    let context = RenderContext(design: DesignTokens(), owner: RenderOwner(), perform: { _ in }) { id, value in
        writes.append("\(id) \(value)")
    }
    let node = ViewNode(api: 0, arguments: [.boolBinding(4, true), .stringBinding(7, "Ada"), .bool(true), nil])
    let flag = context.boolBinding(node, 0)
    let text = context.stringBinding(node, 1)
    #expect(flag?.wrappedValue == true)
    #expect(text?.wrappedValue == "Ada")
    flag?.wrappedValue = false
    text?.wrappedValue = "Grace"
    #expect(writes == ["4 bool(false)", "7 string(\"Grace\")"])
    #expect(context.boolBinding(node, 1) == nil)
    #expect(context.stringBinding(node, 0) == nil)
    #expect(context.boolBinding(node, 2) == nil)
    #expect(context.boolBinding(node, 3) == nil)
    #expect(context.stringBinding(node, 9) == nil)
}

@MainActor
@Test("A child view named Text keeps its content")
func aChildViewNamedTextKeepsItsContent() throws {
    let source = """
    import SwiftUI

    struct Text: View {
        var body: some View { Image(systemName: "star") }
    }

    struct ContentView: View {
        var body: some View { Text().bold() }
    }
    """
    guard case .compiled(let compiled) = compileProgram(source: source),
          case .rendered(let view) = evaluateRootView(compiled).outcome else {
        Issue.record("engine did not produce a view")
        return
    }
    let image = try #require(snapshotPNG(of: InterpretedView(node: view)))
    #expect(showsInk(image))
}

@MainActor
@Test("Design tokens change fonts and colors")
func designTokensChangeFontsAndColors() throws {
    let source = """
    import SwiftUI

    struct ContentView: View {
        var body: some View {
            VStack {
                Text("Brand").font(.title).foregroundStyle(.red).background { Divider() }
            }
        }
    }
    """
    guard case .compiled(let compiled) = compileProgram(source: source),
          case .rendered(let view) = evaluateRootView(compiled).outcome else {
        Issue.record("engine did not produce a view")
        return
    }
    let plain = snapshotPNG(of: InterpretedView(node: view))
    func image(_ tokens: DesignTokens) -> Data? {
        snapshotPNG(of: InterpretedView(node: view, tokens: tokens))
    }
    #expect(plain != nil)
    #expect(image(DesignTokens(fonts: ["title": .caption])) != plain)
    #expect(image(DesignTokens(colors: ["red": .green])) != plain)
    #expect(image(DesignTokens(fonts: ["caption": .title], colors: ["blue": .green])) == plain)
}

@MainActor
@Test("Design tokens reach values stored in variables")
func designTokensReachStoredValues() throws {
    let source = """
    import SwiftUI

    struct ContentView: View {
        let brand: Color = .red
        let heading: Font = .title

        var body: some View {
            VStack {
                Text("Brand").font(heading).foregroundStyle(brand).background { Divider() }
            }
        }
    }
    """
    guard case .compiled(let compiled) = compileProgram(source: source),
          case .rendered(let view) = evaluateRootView(compiled).outcome else {
        Issue.record("engine did not produce a view")
        return
    }
    let plain = snapshotPNG(of: InterpretedView(node: view))
    func image(_ tokens: DesignTokens) -> Data? {
        snapshotPNG(of: InterpretedView(node: view, tokens: tokens))
    }
    #expect(plain != nil)
    #expect(image(DesignTokens(fonts: ["title": .caption])) != plain)
    #expect(image(DesignTokens(colors: ["red": .green])) != plain)
    #expect(image(DesignTokens(fonts: ["caption": .title], colors: ["blue": .green])) == plain)
}

private struct PressProbe: View {
    @State private var count = 0

    var body: some View {
        VStack {
            Text("Count: \(count)")
            RecordingButton("Add") { count += 1 }
        }
    }
}

@MainActor
@Test("A fixed window draw shows its content")
func aFixedWindowDrawShowsItsContent() throws {
    let image = try #require(snapshotPNG(of: Text("ink").background(Color.white), inFixedSize: CGSize(width: 100, height: 40)))
    #expect(showsInk(image))
}

@MainActor
@Test("A native button can be pressed")
func aNativeButtonCanBePressed() throws {
    let live = LiveSnapshot(PressProbe())
    defer { live.finish() }
    let before = live.image()
    #expect(live.press(button: 0))
    #expect(before != nil)
    #expect(live.image() != before)
}

@MainActor
@Test("Links in interpreted views cannot open")
func linksInInterpretedViewsCannotOpen() {
    var blocked: [URL] = []
    let view = SandboxedContent(onBlockedLink: { blocked.append($0) }) { LinkProbe() }
    _ = snapshotPNG(of: view)
    #expect(blocked.first?.host == "example.com")
}

@MainActor
@Test("Oversized views produce no image", arguments: ["1e9", "8192"], ["1e9", "8192", "0", "1"])
func oversizedViewsProduceNoImage(side: String, height: String) throws {
    if height == "0" || height == "1", side == "8192" { return }
    let source = """
    import SwiftUI

    struct ContentView: View {
        var body: some View {
            Text("a").frame(width: \(side), height: \(height))
        }
    }
    """
    guard case .compiled(let compiled) = compileProgram(source: source),
          case .rendered(let view) = evaluateRootView(compiled).outcome else {
        Issue.record("engine did not produce a view")
        return
    }
    #expect(snapshotPNG(of: InterpretedView(node: view)) == nil)
}

@Test("Trapping program traps like swiftc", arguments: ConformanceLayout.trappingPrograms)
func trappingProgramTrapsLikeSwiftc(program: ConformanceProgram) async throws {
    let source = try program.source()
    let fixture = ConformanceLayout.capabilityFixture(for: program.relativePath)
    let binary = try await NativeCompiler.compiledProgram(source: source, trapping: true)
    let native = try await ProcessRunner.run(executable: binary, arguments: [], environment: CapabilityStub.environment(fixture: fixture), timeout: 60)
    #expect(native.exit.failedAtRuntime, "swiftc build ended with \(native.exit) instead of trapping")
    #expect(!native.stdout.isEmpty, "the program must print before it traps")

    let engine = runProgram(source: source, capabilities: CapabilityStub.access(fixture: fixture))
    #expect(engine.outcome.trap != nil, "engine outcome was \(engine.outcome.summary)")
    let outputsMatch = Data(engine.output.utf8) == native.stdout
    #expect(
        outputsMatch,
        "\(OutputComparison.difference(native: native.stdout, engine: Data(engine.output.utf8)))"
    )
}

@Test("Rejected program is refused with the expected diagnostic", arguments: ConformanceLayout.rejectedExpectations)
func rejectedProgramIsRefused(expectation: RejectedExpectation) async throws {
    let code = try #require(DiagnosticCode(rawValue: expectation.code), "unknown code \(expectation.code)")
    let source = try String(contentsOf: expectation.url, encoding: .utf8)

    let swiftcAccepts = try await NativeCompiler.swiftcAccepts(source: source)
    #expect(
        swiftcAccepts == expectation.swiftcAccepts,
        "swiftc \(swiftcAccepts ? "accepts" : "rejects") the program but expectations.json says swiftcAccepts is \(expectation.swiftcAccepts)"
    )

    let engine = try PackageFixtures.run(source: source)
    guard let diagnostics = engine.outcome.diagnostics else {
        Issue.record("engine outcome was \(engine.outcome.summary) instead of rejected")
        return
    }
    let reported = diagnostics.map(\.summary).joined(separator: "; ")
    let programFile: String? = PackageFixtures.imported(by: source).isEmpty ? nil : PackageFixtures.programFileName
    let hasExpectedDiagnostic = diagnostics.contains { $0.code == code && $0.line == expectation.line && $0.file == programFile }
    #expect(
        hasExpectedDiagnostic,
        "expected \(code.rawValue) at line \(expectation.line), engine reported: \(reported)"
    )
    #expect(engine.output.isEmpty, "a rejected program must not run, but it printed \(engine.output.debugDescription)")
}

private func nestedAnnotations(_ depth: Int) -> String {
    guard depth > 0 else { return "Text(\"end\")" }
    return "Chart { RuleMark(y: .value(\"a\", 1)).annotation { \(nestedAnnotations(depth - 1)) } }"
}

private func nestedChartBranches(_ depth: Int) -> String {
    guard depth > 0 else { return "PointMark(x: .value(\"a\", 1), y: .value(\"b\", 2))" }
    let inner = nestedChartBranches(depth - 1)
    return depth.isMultiple(of: 2)
        ? "ForEach([1], id: \\.self) { _ in \(inner) }"
        : "if flag { \(inner) }"
}

private func nestedMasks(_ depth: Int) -> String {
    guard depth > 0 else { return "PointMark(x: .value(\"a\", 1), y: .value(\"b\", 2))" }
    return "PointMark(x: .value(\"a\", 1), y: .value(\"b\", 2)).mask { \(nestedMasks(depth - 1)) }"
}

private let deepChartBodies = [
    "Chart { PointMark(x: .value(\"a\", 1), y: .value(\"b\", 2))" + String(repeating: ".opacity(1)", count: 125) + " }",
    nestedAnnotations(40),
    "Chart { \(nestedChartBranches(60)) }",
    "Chart { PointMark(x: .value(\"a\", 1), y: .value(\"b\", 2)) }.chartYAxis { AxisMarks(values: .automatic(desiredCount: 100)) { _ in AxisGridLine(); AxisTick(); AxisValueLabel() } }",
    "Chart { PointMark(x: .value(\"a\", 1e9), y: .value(\"b\", -1e9)) }.chartXAxis { AxisMarks(position: .top, values: .automatic(desiredCount: 0)) { _ in AxisValueLabel() } }",
    "Chart { PointMark(x: .value(\"a\", 1), y: .value(\"b\", 2)) }.chartXAxis { AxisMarks(values: [-1e9, 0.5, 1e9]) }.chartYAxis { AxisMarks(values: [-1_000_000_000, 1_000_000_000]) }",
    "Chart { PointMark(x: .value(\"a\", Date.distantPast), y: .value(\"b\", \"c\")) }.chartXAxis { AxisMarks(values: [Date.distantPast, Date.distantFuture]) }.chartYAxis { AxisMarks(values: [\"\", \"c\", \"c\"]) }",
    "Chart { PointMark(x: .value(\"a\", 1), y: .value(\"b\", 2)) }.chartXAxis { AxisMarks(values: [\"Mon\"]) }",
    "Chart { PointMark(x: .value(\"a\", 1), y: .value(\"b\", 2)) }.chartXAxis { AxisMarks(values: [Date.distantPast]) { _ in AxisValueLabel(format: .dateTime.month()) } }",
    "Chart { PointMark(x: .value(\"a\", \"Mon\"), y: .value(\"b\", 2)) }.chartXAxis { AxisMarks(values: [1, 2.5]) }",
    "Chart { PointMark(x: .value(\"a\", \"Mon\"), y: .value(\"b\", 2)) }.chartXAxis { AxisMarks(values: [Date.distantFuture]) }",
    "Chart { PointMark(x: .value(\"a\", Date.distantPast), y: .value(\"b\", 2)) }.chartXAxis { AxisMarks(values: [\"Mon\"]) }",
    "Chart { PointMark(x: .value(\"a\", Date.distantPast), y: .value(\"b\", 2)) }.chartXAxis { AxisMarks(values: [1]) { _ in } }",
    "Chart { PointMark(x: .value(\"a\", 1), y: .value(\"b\", 2)) }.chartXAxis { AxisMarks(values: [0, 1000, 2000, 3000, 4000, 5000, 6000, 7000, 8000, 9000, 10000, 11000, 12000, 13000, 14000, 15000, 16000, 17000, 18000, 19000, 20000, 21000, 22000, 23000, 24000, 25000, 26000, 27000, 28000, 29000, 30000, 31000, 32000, 33000, 34000, 35000, 36000, 37000, 38000, 39000, 40000, 41000, 42000, 43000, 44000, 45000, 46000, 47000, 48000, 49000, 50000, 51000, 52000, 53000, 54000, 55000, 56000, 57000, 58000, 59000, 60000, 61000, 62000, 63000, 64000, 65000, 66000, 67000, 68000, 69000, 70000, 71000, 72000, 73000, 74000, 75000, 76000, 77000, 78000, 79000, 80000, 81000, 82000, 83000, 84000, 85000, 86000, 87000, 88000, 89000, 90000, 91000, 92000, 93000, 94000, 95000, 96000, 97000, 98000, 99000]) }",
    "Chart { \(nestedMasks(60)) }",
]

@MainActor
@Test("Deep charts draw without crashing or hanging", arguments: deepChartBodies.indices)
func deepChartsDraw(index: Int) throws {
    let source = """
    import Charts
    import SwiftUI

    struct ContentView: View {
        let flag = true

        var body: some View {
            \(deepChartBodies[index])
        }
    }
    """
    guard case .compiled(let compiled) = compileProgram(source: source) else {
        Issue.record("engine rejected chart \(index): \(runProgram(source: source).outcome.summary)")
        return
    }
    guard case .rendered(let view) = evaluateRootView(compiled).outcome else {
        Issue.record("engine did not produce a view")
        return
    }
    let start = ContinuousClock.now
    let image = snapshotPNG(of: InterpretedView(node: view), inFixedSize: CGSize(width: 300, height: 300))
    #expect(ContinuousClock.now - start < .seconds(20))
    #expect(image.map(showsInk) == true)
}

private func countsPixels(near target: (red: Int, green: Int, blue: Int), in png: Data?) -> Int {
    guard let png, let bitmap = NSBitmapImageRep(data: png), bitmap.samplesPerPixel >= 3, bitmap.bitsPerSample == 8 else { return 0 }
    var count = 0
    var pixel = [Int](repeating: 0, count: bitmap.samplesPerPixel)
    for y in stride(from: 0, to: bitmap.pixelsHigh, by: 2) {
        for x in stride(from: 0, to: bitmap.pixelsWide, by: 2) {
            bitmap.getPixel(&pixel, atX: x, y: y)
            if abs(pixel[0] - target.red) < 60, abs(pixel[1] - target.green) < 60, abs(pixel[2] - target.blue) < 60 {
                count += 1
            }
        }
    }
    return count
}

@MainActor
@Test("A chart palette token colors the chart's series")
func aChartPaletteTokenColorsTheSeries() throws {
    let source = """
    import Charts
    import SwiftUI

    struct ContentView: View {
        var body: some View {
            Chart {
                BarMark(x: .value("Name", "a"), y: .value("Value", 3))
                    .foregroundStyle(by: .value("Kind", "first"))
                BarMark(x: .value("Name", "b"), y: .value("Value", 5))
                    .foregroundStyle(by: .value("Kind", "second"))
            }
            .frame(width: 200, height: 150)
        }
    }
    """
    guard case .compiled(let compiled) = compileProgram(source: source),
          case .rendered(let view) = evaluateRootView(compiled).outcome else {
        Issue.record("engine did not produce a view")
        return
    }
    let magenta = (red: 255, green: 0, blue: 255)
    let teal = (red: 0, green: 128, blue: 128)
    let plain = snapshotPNG(of: InterpretedView(node: view))
    let branded = snapshotPNG(of: InterpretedView(
        node: view,
        tokens: DesignTokens(chartPalette: [Color(red: 1, green: 0, blue: 1), Color(red: 0, green: 0.5, blue: 0.5)])
    ))
    #expect(plain != nil)
    #expect(branded != plain)
    #expect(countsPixels(near: magenta, in: plain) == 0)
    #expect(countsPixels(near: teal, in: plain) == 0)
    #expect(countsPixels(near: magenta, in: branded) > 100)
    #expect(countsPixels(near: teal, in: branded) > 100)
    #expect(snapshotPNG(of: InterpretedView(node: view, tokens: DesignTokens(colors: ["blue": .green]))) == plain)
}

private let paletteKeyPrograms = [
    "BarMark(x: .value(\"N\", \"a\"), y: .value(\"V\", 3)).foregroundStyle(by: .value(\"K\", 1))\nBarMark(x: .value(\"N\", \"b\"), y: .value(\"V\", 5)).foregroundStyle(by: .value(\"K\", 2))",
    "BarMark(x: .value(\"N\", \"a\"), y: .value(\"V\", 3)).foregroundStyle(by: .value(\"K\", 1.5))\nBarMark(x: .value(\"N\", \"b\"), y: .value(\"V\", 5)).foregroundStyle(by: .value(\"K\", 2.5))",
    (0..<5).map { "BarMark(x: .value(\"N\", \"\($0)\"), y: .value(\"V\", \($0 + 1))).foregroundStyle(by: .value(\"K\", \"s\($0)\"))" }.joined(separator: "\n"),
    (0..<4).map { "BarMark(x: .value(\"D\", Date(timeIntervalSince1970: \($0 / 2) * 86_400), unit: .day), y: .value(\"V\", \($0 + 1))).foregroundStyle(by: .value(\"K\", \"s\($0 % 2)\"))" }.joined(separator: "\n"),
]

@MainActor
@Test("A chart palette draws numeric keys and more series than colors", arguments: paletteKeyPrograms.indices)
func aChartPaletteDrawsAnyKeys(index: Int) throws {
    let source = """
    import Charts
    import SwiftUI

    struct ContentView: View {
        var body: some View {
            Chart {
                \(paletteKeyPrograms[index])
            }
            .frame(width: 200, height: 150)
        }
    }
    """
    guard case .compiled(let compiled) = compileProgram(source: source),
          case .rendered(let view) = evaluateRootView(compiled).outcome else {
        Issue.record("engine did not produce a view")
        return
    }
    let tokens = DesignTokens(chartPalette: [Color(red: 1, green: 0, blue: 1), Color(red: 0, green: 0.5, blue: 0.5)])
    let image = snapshotPNG(of: InterpretedView(node: view, tokens: tokens))
    #expect(image.map(showsInk) == true)
}

@MainActor
@Test("A chart palette keeps its order and explicit mark colors")
func aChartPaletteKeepsOrderAndExplicitColors() throws {
    let source = """
    import Charts
    import SwiftUI

    struct ContentView: View {
        var body: some View {
            Chart {
                BarMark(x: .value("Name", "a"), y: .value("Value", 5))
                    .foregroundStyle(by: .value("Kind", "first"))
                BarMark(x: .value("Name", "b"), y: .value("Value", 5))
                    .foregroundStyle(by: .value("Kind", "second"))
                RuleMark(y: .value("Goal", 2))
                    .foregroundStyle(.red)
            }
            .chartLegend(.hidden)
            .frame(width: 200, height: 150)
        }
    }
    """
    guard case .compiled(let compiled) = compileProgram(source: source),
          case .rendered(let view) = evaluateRootView(compiled).outcome else {
        Issue.record("engine did not produce a view")
        return
    }
    let tokens = DesignTokens(chartPalette: [Color(red: 1, green: 0, blue: 1), Color(red: 0, green: 0.5, blue: 0.5)])
    let image = try #require(snapshotPNG(of: InterpretedView(node: view, tokens: tokens)))
    let bitmap = try #require(NSBitmapImageRep(data: image))
    let half = bitmap.pixelsWide / 2
    let left = try #require(bitmap.cropped(x: 0, width: half))
    let right = try #require(bitmap.cropped(x: half, width: bitmap.pixelsWide - half))
    let magenta = (red: 255, green: 0, blue: 255)
    let teal = (red: 0, green: 128, blue: 128)
    #expect(countsPixels(near: magenta, in: left) > 100)
    #expect(countsPixels(near: teal, in: left) == 0)
    #expect(countsPixels(near: teal, in: right) > 100)
    #expect(countsPixels(near: magenta, in: right) == 0)
    #expect(countsPixels(near: (red: 255, green: 59, blue: 48), in: image) > 20)
}

extension NSBitmapImageRep {
    fileprivate func cropped(x: Int, width: Int) -> Data? {
        guard let image = cgImage?.cropping(to: CGRect(x: x, y: 0, width: width, height: pixelsHigh)) else { return nil }
        return NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:])
    }
}

@MainActor
@Test func thePresentationGateRefusesAFastStreamOfPresentations() async {
    var refusals: [ProgramFailure] = []
    let gate = PresentationGate { refusals.append($0) }
    for key in 0..<maximumPresentationsPerWindow {
        #expect(gate.allows(key, identity: .flag))
        #expect(gate.allows(key, identity: .flag))
        gate.ended(key)
    }
    #expect(!gate.allows(maximumPresentationsPerWindow, identity: .flag))
    #expect(!gate.allows(0, identity: .flag))
    try? await Task.sleep(for: .milliseconds(20))
    #expect(refusals.map(\.reason) == [.tooManyPresentations])
}

@MainActor
@Test("A navigation container holding more screens than its depth draws only the levels its depth names")
func aContainerWithMoreScreensThanItsDepthDraws() {
    let screens = (0..<3).map { index in
        ViewNode(api: navigationScreenViewAPI, arguments: [.int(index), .views([]), .int(index + 1)])
    }
    let container = ViewNode(api: navigationContainerViewAPI, arguments: [.views([]), .views(screens), .int(1), .action(0), .action(1), .bool(true), .int(3)])
    #expect(container.navigationLevels.count == 2)
    #expect(snapshotPNG(of: InterpretedView(node: container)) != nil)
}

@Test(arguments: [
    ("", "denied\n", ProgramExit.exited(0)),
    ("nonsense", "", ProgramExit.exited(2)),
    ("1,2,3,4", "1.0\n", ProgramExit.exited(0)),
    ("1,2", "1.0\n", ProgramExit.exited(0)),
])
func duiReadsItsLocationFromTheEnvironment(_ value: String, _ printed: String, _ exit: ProgramExit) async throws {
    let folder = ConformanceLayout.repositoryRoot.appending(path: ".build/paperplane-location-programs")
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    let program = folder.appending(path: "locate.swift")
    try """
    import Capabilities

    do {
        print(try await Location.current().coordinate.latitude)
    } catch let error as Location.Failure {
        print(error)
    }
    """.write(to: program, atomically: true, encoding: .utf8)
    let output = try await ProcessRunner.run(executable: paperplaneExecutable, arguments: ["run", program.path], environment: ["PAPER_PLANE_LOCATION": value], timeout: 60)
    #expect(output.exit == exit, "\(output.stderrText)")
    #expect(String(decoding: output.stdout, as: UTF8.self) == printed)
}

@Test(arguments: [
    (["--location", "nonsense"], "", ProgramExit.exited(2)),
    (["--location", "91,0"], "", ProgramExit.exited(2)),
    (["--location", "1.5,2"], "1.5\n", ProgramExit.exited(0)),
    (["--location", "denied"], "denied\n", ProgramExit.exited(0)),
])
func duiReadsItsLocationFromTheFlag(_ flag: [String], _ printed: String, _ exit: ProgramExit) async throws {
    let folder = ConformanceLayout.repositoryRoot.appending(path: ".build/paperplane-location-programs")
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    let program = folder.appending(path: "locate-with-a-flag.swift")
    try """
    import Capabilities

    do {
        print(try await Location.current().coordinate.latitude)
    } catch let error as Location.Failure {
        print(error)
    }
    """.write(to: program, atomically: true, encoding: .utf8)
    let output = try await ProcessRunner.run(executable: paperplaneExecutable, arguments: ["run", program.path] + flag, timeout: 60)
    #expect(output.exit == exit, "\(output.stderrText)")
    #expect(String(decoding: output.stdout, as: UTF8.self) == printed)
}
