import AppKit
import BindingGenerator
import CryptoKit
import Engine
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

extension InteractionStep: Decodable {
    private enum Keys: String, CodingKey {
        case toggle
        case to
        case type
        case text
    }

    public init(from decoder: any Decoder) throws {
        if let index = try? decoder.singleValueContainer().decode(Int.self) {
            self = .press(index)
            return
        }
        let container = try decoder.container(keyedBy: Keys.self)
        if let index = try container.decodeIfPresent(Int.self, forKey: .toggle) {
            self = .toggle(index, to: try container.decode(Bool.self, forKey: .to))
        } else {
            self = .type(try container.decode(Int.self, forKey: .type), text: try container.decode(String.self, forKey: .text))
        }
    }

    var swiftLiteral: String {
        switch self {
        case .press(let index): ".press(\(index))"
        case .toggle(let index, let value): ".toggle(\(index), to: \(value))"
        case .type(let index, let text): ".type(\(index), text: \(text.debugDescription))"
        }
    }
}

struct Interaction: Decodable, Sendable, CustomTestStringConvertible {
    let file: String
    let steps: [InteractionStep]

    var testDescription: String { file }

    var url: URL {
        ConformanceLayout.interactiveDirectory.appending(path: file)
    }

    static let all: [Interaction] = {
        let list = ConformanceLayout.interactiveDirectory.appending(path: "interactions.json")
        return (try? Data(contentsOf: list)).flatMap { try? JSONDecoder().decode([Interaction].self, from: $0) } ?? []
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
        "enums", "arrays", "optionals", "strings", "value-semantics",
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

    static let acceptedPrograms = programs(under: acceptedDirectory)
    static let trappingPrograms = programs(under: trappingDirectory)
    static let renderedPrograms = programs(under: renderedDirectory)
    static let rejectedExpectations: [RejectedExpectation] = (try? loadRejectedExpectations()) ?? []

    static func loadRejectedExpectations() throws -> [RejectedExpectation] {
        let data = try Data(contentsOf: expectationsFile)
        return try JSONDecoder().decode([RejectedExpectation].self, from: data)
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
            guard let url = next as? URL, url.pathExtension == "swift" else { continue }
            let resolved = url.resolvingSymlinksInPath()
            let relativePath = String(resolved.path.dropFirst(resolvedRoot.path.count + 1))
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

enum ProcessRunner {
    static func run(
        executable: URL,
        arguments: [String],
        workingDirectory: URL? = nil,
        timeout: TimeInterval
    ) async throws -> ProcessOutput {
        try await withCheckedThrowingContinuation { continuation in
            Thread.detachNewThread {
                do {
                    let output = try runBlocking(
                        executable: executable,
                        arguments: arguments,
                        workingDirectory: workingDirectory,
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

        let process = Process()
        process.executableURL = executable
        process.arguments = arguments
        process.currentDirectoryURL = workingDirectory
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

    static func interactiveDriver(steps: [InteractionStep]) -> String {
        let literal = "[" + steps.map(\.swiftLiteral).joined(separator: ", ") + "]"
        return """

        typealias Button<Label: View> = RecordingButton<Label>
        typealias Toggle<Label: View> = RecordingToggle<Label>
        typealias TextField<Label: View> = RecordingTextField<Label>
        let steps: [InteractionStep] = \(literal)
        exit(writeInteractiveSnapshots(of: ContentView(), steps: steps, toDirectory: CommandLine.arguments[1]) ? 0 : 1)
        """
    }

    static func compiledInteractive(source: String, steps: [InteractionStep]) async throws -> URL {
        let snapshotSource = try String(contentsOf: ConformanceLayout.snapshotSource, encoding: .utf8)
        let compiledSource = source + interactiveDriver(steps: steps)
        let directory = cacheDirectory(flavor: "interactive", source: snapshotSource + compiledSource)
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

    private static func cacheDirectory(flavor: String, source: String) -> URL {
        let digest = SHA256.hash(data: Data("\(compilerVersion)\n\(flavor)\n\(source)".utf8))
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
        var arguments = ["swiftc", "-swift-version", "6"]
        if emittingSIL {
            arguments.append("-emit-sil")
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

@Test("Accepted program matches swiftc", arguments: ConformanceLayout.acceptedPrograms)
func acceptedProgramMatchesSwiftc(program: ConformanceProgram) async throws {
    let source = try program.source()
    let binary = try await NativeCompiler.compiledProgram(source: source, trapping: false)
    let native = try await ProcessRunner.run(executable: binary, arguments: [], timeout: 60)
    #expect(native.exit == .exited(0), "swiftc build ended with \(native.exit)")

    let engine = runProgram(source: source)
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

@MainActor
@Test("Rendered program matches swiftc pixel for pixel", arguments: ConformanceLayout.renderedPrograms)
func renderedProgramMatchesSwiftc(program: ConformanceProgram) async throws {
    let source = try program.source()
    let binary = try await NativeCompiler.compiledRenderer(source: source)
    let imagePath = FileManager.default.temporaryDirectory
        .appending(path: "dui-\(UUID().uuidString).png")
    defer { try? FileManager.default.removeItem(at: imagePath) }
    let native = try await ProcessRunner.run(executable: binary, arguments: [imagePath.path], timeout: 60)
    #expect(native.exit == .exited(0), "swiftc build ended with \(native.exit)")
    let nativeImage = try Data(contentsOf: imagePath)

    guard case .compiled(let compiled) = compileProgram(source: source) else {
        Issue.record("engine rejected the program: \(runProgram(source: source).outcome.summary)")
        return
    }
    let result = evaluateRootView(compiled)
    #expect(Data(result.output.utf8) == native.stdout, "\(OutputComparison.difference(native: native.stdout, engine: Data(result.output.utf8)))")
    guard case .rendered(let view) = result.outcome else {
        Issue.record("engine did not produce a view")
        return
    }
    #expect(result.leftover == LeakReport(liveObjects: 0, liveBytes: 0))
    let engineImage = try #require(snapshotPNG(of: InterpretedView(node: view)))
    #expect(!nativeImage.isEmpty)
    #expect(program.relativePath.hasSuffix("vstack-empty.swift") || showsInk(nativeImage), "the swiftc image is blank")
    #expect(engineImage == nativeImage, "images differ: swiftc \(nativeImage.count) bytes, engine \(engineImage.count) bytes")
}

private let maximumSweepDraws = 5000
private let drawsPerValue = 1
private let drawsPerNumberStyle = 3

private func sampledValues(_ names: [String]) -> [ViewArgument] {
    let last = max(names.count - 1, 0)
    return Array(Set([0, last / 2, last])).sorted().map { .int($0) }
}

private func nested(_ name: String, _ depth: Int) -> String {
    String(repeating: "\(name) { ", count: depth) + "Text(\"deep\")" + String(repeating: " }", count: depth)
}

private let extremeViewExpressions: [String] = [
    "Text(\"a\").lineLimit(1000000000, reservesSpace: true)",
    "Text(\"a\").frame(width: 1e9, height: 1e9)",
    "Text(\"a\").opacity(-1).padding(-100000)",
    "ScrollView { LazyVStack(spacing: 1e9) { Text(\"a\"); Text(\"b\") } }.contentMargins(1e9)",
    "ScrollView { LazyVStack(spacing: -1e9) { Text(\"a\"); Text(\"b\") } }.contentMargins(-1e9)",
    "HStack(spacing: -1e9) { Text(\"a\"); Text(\"b\") }",
    "HStack(spacing: 1e9) { Text(\"a\"); Text(\"b\") }",
    "VStack(spacing: 1e9) { Text(\"a\"); Text(\"b\") }",
    "Text(\"a\").frame(width: 1e9, height: 1e9).drawingGroup()",
    "Text(\"a\").frame(width: 1e9, height: 1e9).blur(radius: 1e9)",
    "Text(\"a\").frame(width: 1e9, height: 1e9).shadow(radius: 1e9).compositingGroup()",
    String(repeating: "VStack { ", count: 60) + "Text(\"deep\")" + String(repeating: " }", count: 60),
    String(repeating: "VStack { ", count: 90) + "Text(\"deep\")" + String(repeating: " }", count: 90),
    "Text(\"a\")" + String(repeating: ".padding(1)", count: 127),
    String(repeating: "Grid { GridRow { ", count: 30) + "Text(\"deep\")" + String(repeating: " } }", count: 30),
    String(repeating: "ViewThatFits { ", count: 40) + "Text(\"deep\")" + String(repeating: " }", count: 40),
    "Grid(horizontalSpacing: 1e9, verticalSpacing: -1e9) { GridRow { Text(\"a\"); Text(\"b\") } }",
    "Text(\"a\").frame(minWidth: 1e9, maxWidth: -1e9)",
    nested("ScrollView", 90),
    nested("ControlGroup", 90),
    "Grid { GridRow { Text(\"a\") } }" + String(repeating: ".padding(1)", count: 100),
    "Menu(content: { Text(\"a\") }, label: { Button(\"b\") { } })",
    "NavigationStack { NavigationLink(destination: { Text(\"a\") }, label: { Button(\"b\") { } }) }",
    "Button(action: { }) { Menu(\"a\") { Text(\"b\") } }",
    "Button(action: { }) { NavigationLink(\"a\") { Text(\"b\") } }",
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
    nested("Form", 90),
    nested("NavigationStack", 90),
    nested("ViewThatFits", 90),
    String(repeating: "Grid { GridRow { ", count: 45) + "Text(\"deep\")" + String(repeating: " } }", count: 45),
    "Text(\"a\")" + String(repeating: ".scaleEffect(1e9)", count: 40),
    "Text(\"a\")" + String(repeating: ".scaleEffect(1e9)", count: 40) + ".scaleEffect(0)",
]

@MainActor
@Test("Extreme view arguments do not crash the host", arguments: extremeViewExpressions)
func extremeViewArgumentsDoNotCrash(expression: String) throws {
    let source = """
    import SwiftUI

    struct ContentView: View {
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
    _ = snapshotPNG(of: InterpretedView(node: view))
    _ = snapshotPNG(of: InterpretedView(node: view), inFixedSize: CGSize(width: 400, height: 400))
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
    let deadline = ContinuousClock.now + .seconds(30)
    while !model.isIdle, ContinuousClock.now < deadline {
        try? await Task.sleep(for: .milliseconds(5))
    }
    return model.isIdle
}

private func actionID(at position: Int, in root: ViewNode) -> Int? {
    var ids: [Int] = []
    func visit(_ node: ViewNode) {
        for argument in node.arguments {
            switch argument {
            case .action(let id)?: ids.append(id)
            case .view(let child)?: visit(child)
            case .views(let children)?: children.forEach(visit)
            default: break
            }
        }
    }
    visit(root)
    return position < ids.count ? ids[position] : nil
}

extension ViewArgument {
    var isBinding: Bool {
        switch self {
        case .boolBinding, .stringBinding: true
        default: false
        }
    }
}

private func engineControlKey(for step: InteractionStep, in node: ViewNode) -> ControlKey? {
    switch step {
    case .press(let position):
        return actionID(at: position, in: node).map { ControlKey(kind: .action, number: $0) }
    case .toggle(let position, _):
        guard let binding = binding(at: position, in: node), binding.isBool, binding.isUnique else { return nil }
        return ControlKey(kind: .binding, number: binding.id)
    case .type(let position, _):
        guard let binding = binding(at: position, in: node), !binding.isBool, binding.isUnique else { return nil }
        return ControlKey(kind: .binding, number: binding.id)
    }
}

private func bindingArguments(in root: ViewNode) -> [ViewArgument] {
    var found: [ViewArgument] = []
    func visit(_ node: ViewNode) {
        for argument in node.arguments {
            switch argument {
            case let binding? where binding.isBinding: found.append(binding)
            case .view(let child)?: visit(child)
            case .views(let children)?: children.forEach(visit)
            default: break
            }
        }
    }
    visit(root)
    return found
}

private func binding(at position: Int, in root: ViewNode) -> (id: Int, isBool: Bool, isUnique: Bool)? {
    let arguments = bindingArguments(in: root)
    guard position < arguments.count else { return nil }
    let ids = arguments.map { argument -> Int in
        switch argument {
        case .boolBinding(let id, _), .stringBinding(let id, _): id
        default: -1
        }
    }
    let id = ids[position]
    if case .boolBinding = arguments[position] {
        return (id, true, ids.filter { $0 == id }.count == 1)
    }
    return (id, false, ids.filter { $0 == id }.count == 1)
}

private func boundValue(after step: InteractionStep, in root: ViewNode) -> Bool? {
    let arguments = bindingArguments(in: root)
    switch step {
    case .press:
        return nil
    case .toggle(let position, let value):
        guard position < arguments.count, case .boolBinding(_, let current) = arguments[position] else { return false }
        return current == value
    case .type(let position, let text):
        guard position < arguments.count, case .stringBinding(_, let current) = arguments[position] else { return false }
        return current == text
    }
}

@MainActor
@Test("Interactive program matches swiftc after every step", .serialized, arguments: Interaction.all)
func interactiveProgramMatchesSwiftc(interaction: Interaction) async throws {
    let source = try String(contentsOf: interaction.url, encoding: .utf8)
    let binary = try await NativeCompiler.compiledInteractive(source: source, steps: interaction.steps)
    let directory = FileManager.default.temporaryDirectory.appending(path: "dui-\(UUID().uuidString)")
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: directory) }
    let native = try await ProcessRunner.run(executable: binary, arguments: [directory.path], timeout: 60)
    #expect(native.exit == .exited(0), "swiftc build ended with \(native.exit)")

    guard case .compiled(let compiled) = compileProgram(source: source) else {
        Issue.record("engine rejected the program: \(runProgram(source: source).outcome.summary)")
        return
    }
    let session = ProgramSession(compiled)
    guard case .rendered(let first) = session.outcome else {
        Issue.record("engine did not produce a view")
        return
    }
    let model = ProgramModel(node: first) { events in
        if case .rendered(let view) = await session.handle(events) { return view }
        return nil
    }
    let view = ProgramView(model: model) { control, identity in
        let kind: ControlKind = identity.isAction ? .action : .binding
        return AnyView(control.background(FrameReporter(ControlKey(kind: kind, number: identity.id))))
    }
    let live = LiveSnapshot(view) { step, frames in
        model.node.flatMap { engineControlKey(for: step, in: $0) }.flatMap { frames.frames[$0] }
    }
    defer { live.finish() }
    var images = [live.image()]
    for step in interaction.steps {
        if case .toggle(_, let value) = step, let before = model.node.flatMap({ boundValue(after: step, in: $0) }) {
            #expect(!before, "step \(step) already had the value \(value)")
        }
        #expect(live.perform(step), "step \(step) found no control")
        #expect(await waitUntilIdle(model))
        if let reached = model.node.flatMap({ boundValue(after: step, in: $0) }) {
            #expect(reached, "step \(step) did not reach its value")
        }
        images.append(live.image())
    }
    for (index, image) in images.enumerated() {
        let expected = try Data(contentsOf: directory.appending(path: "\(index).png"))
        #expect(image == expected, "image \(index) differs")
    }
    #expect(Set(images.compactMap { $0 }).count > 1, "the steps changed nothing")
    #expect(Data(session.takeOutput().utf8) == native.stdout)
    #expect(session.close() == LeakReport(liveObjects: 0, liveBytes: 0))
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

private struct SweepStyle {
    let flag: Bool
    let fillsDefaults: Bool
}

private let sweepStyles = [
    SweepStyle(flag: true, fillsDefaults: true),
    SweepStyle(flag: false, fillsDefaults: true),
    SweepStyle(flag: true, fillsDefaults: false),
]

private func argument(for parameter: APIParameter, label: ViewNode, style: SweepStyle) -> ViewArgument? {
    if parameter.defaultText != nil, !style.fillsDefaults, parameter.kind != .viewBuilder { return nil }
    return switch parameter.kind {
    case .double, .cgFloat: .double(1)
    case .int, .value: .int(1)
    case .action: .action(0)
    case .bool: .bool(style.flag)
    case .boolBinding: .boolBinding(0, style.flag)
    case .stringBinding: .stringBinding(0, "a")
    case .string, .localizedKey: .string("a")
    case .viewBuilder: .views([label])
    case .unsupportedConcrete, .unsupportedGeneric, .unsupportedBuilder: nil
    }
}

private func node(
    _ index: Int,
    _ entry: APIEntry,
    label: ViewNode,
    replacing target: Int,
    with value: ViewArgument?,
    style: SweepStyle = sweepStyles[0]
) -> ViewNode {
    let parameters = entry.parameters.enumerated().map { offset, parameter in
        offset == target ? value : argument(for: parameter, label: label, style: style)
    }
    return ViewNode(api: index, arguments: (entry.isInitializer ? [] : [.view(label)]) + parameters)
}

@MainActor
@Test("Every generated API with a number survives extreme values")
func everyGeneratedAPISurvivesExtremeNumbers() throws {
    var remainingDraws = maximumSweepDraws
    let sdk = try xcrunSDKPath()
    var reader = InterfaceReader()
    reader.read(frameworkInterfaces(sdk: sdk).compactMap { try? String(contentsOfFile: $0, encoding: .utf8) })
    let entries = reader.entries
    let verbatim = try #require(entries.firstIndex { $0.owner == "Text" && $0.parameters.first?.label == "verbatim" })
    let gridIndex = try #require(entries.firstIndex { $0.owner == "Grid" && $0.isCallable })
    let rowIndex = try #require(entries.firstIndex { $0.owner == "GridRow" && $0.isCallable })
    let label = ViewNode(api: verbatim, arguments: [.string("a")])
    func grid(_ content: ViewNode) -> ViewNode {
        let row = node(rowIndex, entries[rowIndex], label: content, replacing: -1, with: nil)
        return node(gridIndex, entries[gridIndex], label: row, replacing: -1, with: nil)
    }
    for (index, entry) in entries.enumerated() where entry.isCallable {
        for (position, parameter) in entry.parameters.enumerated() {
            let values: [ViewArgument]
            switch parameter.kind {
            case .double, .cgFloat: values = extremeNumbers
            case .int: values = extremeIntegers
            case .value: values = sampledValues(reader.values[parameter.valueType ?? ""] ?? [])
            default: values = []
            }
            for value in values {
                let cost = parameter.kind == .value ? drawsPerValue : drawsPerNumberStyle * sweepStyles.count
                guard remainingDraws >= cost else {
                    Issue.record("the sweep ran out of draws at \(entry.owner).\(entry.name)")
                    return
                }
                remainingDraws -= cost
                if parameter.kind == .value {
                    autoreleasepool {
                        let swept = node(index, entry, label: label, replacing: position, with: value)
                        let image = snapshotPNG(of: InterpretedView(node: swept), inFixedSize: CGSize(width: 100, height: 100))
                        #expect(image != nil, "\(entry.owner).\(entry.name) drew nothing")
                    }
                    continue
                }
                for style in sweepStyles {
                    autoreleasepool {
                        let swept = node(index, entry, label: label, replacing: position, with: value, style: style)
                        _ = snapshotPNG(of: InterpretedView(node: swept))
                        let fixedSize = CGSize(width: 400, height: 400)
                        let alone = snapshotPNG(of: InterpretedView(node: swept), inFixedSize: fixedSize)
                        let inGrid = snapshotPNG(of: InterpretedView(node: grid(swept)), inFixedSize: fixedSize)
                        #expect(alone != nil && inGrid != nil, "\(entry.owner).\(entry.name) drew nothing")
                    }
                }
            }
        }
    }
}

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
          let slow = actionID(at: 0, in: first), let fast = actionID(at: 1, in: first) else {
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
    guard case .rendered(let first) = session.outcome, let field = binding(at: 0, in: first) else {
        Issue.record("engine did not produce a view")
        return
    }
    let model = ProgramModel(node: first) { events in
        if case .rendered(let view) = await session.handle(events) { return view }
        return nil
    }
    let context = RenderContext(design: DesignTokens(), perform: { _ in }, write: { model.write($0, $1) }, pendingValue: { model.pendingValue($0) })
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

@Test("A step at a binding two controls share is refused")
func aStepAtASharedBindingIsRefused() throws {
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
    #expect(engineControlKey(for: .toggle(0, to: true), in: view) == nil)
    #expect(engineControlKey(for: .toggle(1, to: true), in: view) == nil)
    #expect(engineControlKey(for: .type(2, text: "a"), in: view) != nil)
}

@MainActor
@Test("Bridge bindings read the node and write back their id")
func bridgeBindingsReadAndWrite() {
    var writes: [String] = []
    let context = RenderContext(design: DesignTokens(), perform: { _ in }) { id, value in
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
    let binary = try await NativeCompiler.compiledProgram(source: source, trapping: true)
    let native = try await ProcessRunner.run(executable: binary, arguments: [], timeout: 60)
    #expect(native.exit.failedAtRuntime, "swiftc build ended with \(native.exit) instead of trapping")
    #expect(!native.stdout.isEmpty, "the program must print before it traps")

    let engine = runProgram(source: source)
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

    let engine = runProgram(source: source)
    guard let diagnostics = engine.outcome.diagnostics else {
        Issue.record("engine outcome was \(engine.outcome.summary) instead of rejected")
        return
    }
    let reported = diagnostics.map(\.summary).joined(separator: "; ")
    let hasExpectedDiagnostic = diagnostics.contains { $0.code == code && $0.line == expectation.line }
    #expect(
        hasExpectedDiagnostic,
        "expected \(code.rawValue) at line \(expectation.line), engine reported: \(reported)"
    )
    #expect(engine.output.isEmpty, "a rejected program must not run, but it printed \(engine.output.debugDescription)")
}
