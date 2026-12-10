import Engine
import EngineSwiftUI
import Foundation
import SwiftUI
#if canImport(AppKit)
import AppKit
#elseif canImport(UIKit)
import UIKit
#endif

public enum BrandTheme: String, CaseIterable, Identifiable, Sendable {
    case system = "System"
    case ocean = "Ocean"
    case sunset = "Sunset"
    case mono = "Mono"

    public var id: String { rawValue }

    public var tokens: DesignTokens {
        switch self {
        case .system:
            return DesignTokens()
        case .ocean:
            return DesignTokens(
                colors: [
                    "blue": Color(red: 0.04, green: 0.45, blue: 0.72),
                    "purple": Color(red: 0.12, green: 0.34, blue: 0.62),
                    "orange": Color(red: 0.0, green: 0.62, blue: 0.64),
                    "green": Color(red: 0.08, green: 0.58, blue: 0.48),
                    "teal": Color(red: 0.05, green: 0.55, blue: 0.66),
                ],
                chartPalette: [
                    Color(red: 0.04, green: 0.45, blue: 0.72),
                    Color(red: 0.0, green: 0.64, blue: 0.66),
                    Color(red: 0.16, green: 0.32, blue: 0.58),
                    Color(red: 0.25, green: 0.74, blue: 0.76),
                ]
            )
        case .sunset:
            return DesignTokens(
                colors: [
                    "blue": Color(red: 0.86, green: 0.32, blue: 0.18),
                    "purple": Color(red: 0.68, green: 0.20, blue: 0.44),
                    "orange": Color(red: 0.94, green: 0.52, blue: 0.12),
                    "green": Color(red: 0.76, green: 0.40, blue: 0.16),
                    "teal": Color(red: 0.84, green: 0.28, blue: 0.36),
                ],
                chartPalette: [
                    Color(red: 0.86, green: 0.32, blue: 0.18),
                    Color(red: 0.94, green: 0.56, blue: 0.16),
                    Color(red: 0.68, green: 0.20, blue: 0.44),
                    Color(red: 0.96, green: 0.72, blue: 0.28),
                ]
            )
        case .mono:
            return DesignTokens(
                fonts: [
                    "title2": .system(size: 20, weight: .semibold, design: .monospaced),
                    "title3": .system(size: 16, weight: .semibold, design: .monospaced),
                    "headline": .system(size: 14, weight: .semibold, design: .monospaced),
                ],
                colors: [
                    "blue": Color(white: 0.25),
                    "purple": Color(white: 0.42),
                    "orange": Color(white: 0.15),
                    "green": Color(white: 0.32),
                    "teal": Color(white: 0.48),
                ],
                chartPalette: [
                    Color(white: 0.18),
                    Color(white: 0.45),
                    Color(white: 0.68),
                    Color(white: 0.32),
                ]
            )
        }
    }
}

public struct HostEventEntry: Identifiable, Sendable {
    public enum Kind: String, Sendable {
        case prompt = "Host.sendPrompt"
        case emit = "Host.emit"
        case copy = "Host.copy"
        case refusal = "CapabilityRefusal"
        case networkRefusal = "NetworkRefusal"
        case link = "openURL"
        case stream = "Streaming"
        case system = "Host"
    }

    public let id = UUID()
    public let timestamp = Date()
    public let kind: Kind
    public let detail: String
}

public struct StreamingTelemetry: Sendable {
    public var isStreaming = false
    public var streamedBytes = 0
    public var totalBytes = 0
    public var declaredNames: [String] = []
    public var readyAtBytes: Int?
    public var status = ""
}

private final class CallbackHostProvider: HostProvider, @unchecked Sendable {
    private let handler: @Sendable (HostAction) -> Void

    init(handler: @escaping @Sendable (HostAction) -> Void) {
        self.handler = handler
    }

    func answerAvailableAtOnce(for action: HostAction) -> Result<Void, HostCapabilityFailure>? {
        handler(action)
        return .success(())
    }

    func perform(_ action: HostAction) async throws {
        handler(action)
    }
}

@MainActor
public final class ShowcaseHost: ObservableObject {
    @Published public var model: ProgramModel?
    @Published public var diagnostics: [Diagnostic] = []
    @Published public var runtimeFailure: ProgramFailure?
    @Published public var compileTimings: CompileTimings?
    @Published public var events: [HostEventEntry] = []
    @Published public var chatFollowUps: [String] = []
    @Published public var stdoutLines: [String] = []
    @Published public var streaming = StreamingTelemetry()
    @Published public var editableFiles: [SourceFile] = []
    @Published public var selectedFileIndex = 0
    @Published public var presentationStyle: PresentationStyle = .window
    @Published public var brandTheme: BrandTheme = .system
    @Published public var grantLocation = true
    @Published public var grantHostData = true
    @Published public var grantHostActions = true
    @Published public var grantNetwork = true

    public private(set) var currentDemo: ShowcaseDemo?
    private var session: ProgramSession?
    private var streamingTask: Task<Void, Never>?
    private var outputPollTask: Task<Void, Never>?

    public init() {}

    public func select(_ demo: ShowcaseDemo) {
        streamingTask?.cancel()
        outputPollTask?.cancel()
        currentDemo = demo
        editableFiles = demo.files
        selectedFileIndex = max(demo.files.count - 1, 0)
        presentationStyle = demo.preferredStyle
        chatFollowUps = []
        stdoutLines = []
        streaming = StreamingTelemetry()
        appendEvent(.system, "Loaded \(demo.title) (\(demo.files.count) \(demo.files.count == 1 ? "file" : "files"))")
        compileAndRun(files: demo.files)
    }

    public func recompileEditedFiles() {
        streamingTask?.cancel()
        streaming = StreamingTelemetry()
        compileAndRun(files: editableFiles)
    }

    public func resetSession() {
        guard let demo = currentDemo else { return }
        editableFiles = demo.files
        selectedFileIndex = max(demo.files.count - 1, 0)
        chatFollowUps = []
        stdoutLines = []
        streaming = StreamingTelemetry()
        compileAndRun(files: demo.files)
    }

    public func applyCapabilityToggles() {
        streamingTask?.cancel()
        compileAndRun(files: editableFiles)
    }

    public func updateFileContent(_ content: String, at index: Int) {
        guard editableFiles.indices.contains(index) else { return }
        let existing = editableFiles[index]
        editableFiles[index] = SourceFile(name: existing.name, content: content, isLibrary: existing.isLibrary)
    }

    public func recordOpenURL(_ url: URL) {
        appendEvent(.link, "Blocked direct open; handed to host: \(url.absoluteString)")
    }

    public func clearEvents() {
        events = []
    }

    public func replayStreaming() {
        guard !editableFiles.isEmpty else { return }
        streamingTask?.cancel()
        outputPollTask?.cancel()
        session = nil
        model = nil
        diagnostics = []
        runtimeFailure = nil

        let libraries = Array(editableFiles.dropLast())
        guard let entry = editableFiles.last else { return }
        let totalBytes = entry.content.utf8.count
        streaming = StreamingTelemetry(
            isStreaming: true,
            streamedBytes: 0,
            totalBytes: totalBytes,
            declaredNames: [],
            readyAtBytes: nil,
            status: "Streaming \(entry.name)..."
        )
        appendEvent(.stream, "Started StreamingCompiler replay for \(entry.name) (\(totalBytes) bytes)")

        let compiler = StreamingCompiler(libraries: libraries, entryName: entry.name)
        let lines = entry.content.split(separator: "\n", omittingEmptySubsequences: false).map { String($0) + "\n" }

        streamingTask = Task { @MainActor in
            var mountedReady = false
            for (index, line) in lines.enumerated() {
                if Task.isCancelled { return }
                let chunk = index == lines.count - 1 && !entry.content.hasSuffix("\n")
                    ? String(line.dropLast())
                    : line
                let step = compiler.append(chunk)
                switch step {
                case .unchanged(let progress):
                    streaming.streamedBytes = progress.totalBytes
                    streaming.declaredNames = progress.declaredNames
                case .progress(let progress):
                    streaming.streamedBytes = progress.totalBytes
                    streaming.declaredNames = progress.declaredNames
                    streaming.status = "Parsed \(progress.declaredNames.joined(separator: ", "))"
                case .ready(let compiled, let progress):
                    streaming.streamedBytes = progress.totalBytes
                    streaming.declaredNames = progress.declaredNames
                    if !mountedReady {
                        mountedReady = true
                        streaming.readyAtBytes = progress.completePrefixBytes
                        streaming.status = "ContentView ready at \(progress.completePrefixBytes)/\(totalBytes) bytes!"
                        appendEvent(.stream, "Rendered first live frame at \(progress.completePrefixBytes)/\(totalBytes) bytes")
                        mount(compiled: compiled)
                    }
                case .failed(let diags):
                    diagnostics = diags
                    streaming.isStreaming = false
                    streaming.status = "Streaming rejected (\(diags.count) diagnostics)"
                    return
                }
                try? await Task.sleep(for: .milliseconds(16))
            }

            if Task.isCancelled { return }
            let finalResult = compiler.finish()
            streaming.isStreaming = false
            switch finalResult {
            case .compiled(let compiled):
                streaming.streamedBytes = totalBytes
                streaming.status = "Stream complete"
                if !mountedReady {
                    mount(compiled: compiled)
                }
            case .rejected(let diags):
                diagnostics = diags
                streaming.status = "Finished with \(diags.count) diagnostics"
            }
        }
    }

    private func compileAndRun(files: [SourceFile]) {
        outputPollTask?.cancel()
        let timed = compileProgramTimed(files: files)
        compileTimings = timed.timings
        switch timed.result {
        case .rejected(let diags):
            diagnostics = diags
            runtimeFailure = nil
            session = nil
            model = nil
        case .compiled(let compiled):
            diagnostics = []
            mount(compiled: compiled)
        }
    }

    private func mount(compiled: CompiledProgram) {
        let capabilities = buildCapabilities()
        let network = buildNetworkAccess()
        let newSession = ProgramSession(
            compiled,
            network: network,
            capabilities: capabilities,
            lazyRows: .onDemand,
            chrome: .contained
        )
        newSession.capabilityRefused = { [weak self] refusal in
            self?.appendEvent(.refusal, "\(refusal.capability.rawValue) refused (\(refusal.reason))")
        }
        newSession.networkRefused = { [weak self] refusal in
            self?.appendEvent(.networkRefusal, "\(refusal.host ?? refusal.url) refused (\(refusal.reason))")
        }

        switch newSession.outcome {
        case .rendered(let firstNode):
            runtimeFailure = nil
            let newModel = ProgramModel(
                node: firstNode,
                updates: newSession.updates,
                liveTasks: { newSession.liveTaskCount },
                failure: { newSession.failure },
                loadImage: { await newSession.loadImage($0) },
                drawShape: { newSession.shapePath(action: $0, fingerprint: $1, in: $2) },
                drawCanvas: { newSession.canvasDrawing(action: $0, fingerprint: $1, size: $2) },
                lazyRows: newSession.lazyRowHandlers
            )
            newSession.taskReady = { [weak newModel] event in newModel?.deliver(event) }
            newSession.taskFinished = { [weak newModel] token in newModel?.finishTask(token) }
            newSession.startPendingTasks()
            session = newSession
            model = newModel
            startOutputPolling(for: newSession)
        case .trapped:
            runtimeFailure = newSession.failure
            session = newSession
            model = nil
        case .noRootView:
            runtimeFailure = nil
            session = newSession
            model = nil
        }
    }

    private func startOutputPolling(for activeSession: ProgramSession) {
        outputPollTask?.cancel()
        outputPollTask = Task { @MainActor [weak self, weak activeSession] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(250))
                guard let self, let activeSession else { return }
                let chunk = activeSession.takeOutput()
                if !chunk.isEmpty {
                    let newLines = chunk.split(separator: "\n").map(String.init)
                    self.stdoutLines.append(contentsOf: newLines)
                }
                if let failure = activeSession.failure, self.runtimeFailure == nil {
                    self.runtimeFailure = failure
                }
            }
        }
    }

    public var activeAllowedHosts: [String] {
        guard grantNetwork else { return [] }
        return currentDemo?.allowedNetworkHosts ?? []
    }

    private func buildNetworkAccess() -> NetworkAccess {
        let hosts = activeAllowedHosts
        guard !hosts.isEmpty else { return .none }
        return NetworkAccess(policy: NetworkPolicy(allowedHosts: hosts))
    }

    private func buildCapabilities() -> CapabilityAccess {
        let locationFixture = currentDemo?.defaultLocationFixture ?? "37.7749,-122.4194,25"
        let locationAccess: LocationAccess
        if grantLocation, let provider = FixedLocationProvider(demoCoordinate: locationFixture) {
            locationAccess = .granted(provider)
        } else {
            locationAccess = .none
        }

        let hostDataMap = currentDemo?.defaultHostData ?? [:]
        let hostDataAccess: HostDataAccess = grantHostData
            ? .granted(FixedHostDataProvider(strings: hostDataMap))
            : .none

        let hostProvider = CallbackHostProvider { [weak self] action in
            Task { @MainActor in
                self?.handleHostAction(action)
            }
        }
        let hostAccess: HostAccess = grantHostActions
            ? .granted(hostProvider)
            : .none

        return CapabilityAccess(
            location: locationAccess,
            hostData: hostDataAccess,
            host: hostAccess
        )
    }

    private func handleHostAction(_ action: HostAction) {
        switch action {
        case .prompt(let text):
            chatFollowUps.append(text)
            appendEvent(.prompt, text)
        case .emit(let name, let payload):
            appendEvent(.emit, "\(name) → \(payload)")
        case .copy(let text):
            #if canImport(AppKit)
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(text, forType: .string)
            #elseif canImport(UIKit)
            UIPasteboard.general.string = text
            #endif
            appendEvent(.copy, text)
        }
    }

    private func appendEvent(_ kind: HostEventEntry.Kind, _ detail: String) {
        events.insert(HostEventEntry(kind: kind, detail: detail), at: 0)
        if events.count > 100 {
            events.removeLast(events.count - 100)
        }
    }

    public var liveTaskCount: Int {
        session?.liveTaskCount ?? 0
    }
}
