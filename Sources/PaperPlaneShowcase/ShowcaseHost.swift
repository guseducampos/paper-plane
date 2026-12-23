import PaperPlane
import PaperPlaneAgent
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
        case call = "Host.call"
        case agent = "Agent"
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

public struct StreamedSectionItem: Identifiable {
    public let id: String
    public let model: ProgramModel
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
    @Published public var streamedSections: [StreamedSectionItem] = []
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

    @Published var agentText = ""
    @Published var agentAnswers: [Int: String] = [:]
    @Published var pendingApproval: PendingApproval?

    public private(set) var currentDemo: ShowcaseDemo?
    private(set) var session: ProgramSession?
    private var streamedSessions: [ProgramSession] = []
    private var streamingTask: Task<Void, Never>?
    private var outputPollTask: Task<Void, Never>?
    private var agentTask: Task<Void, Never>?
    private var toolbox: AgentToolbox?
    private var conversation: AgentConversation?

    public init() {}

    public func select(_ demo: ShowcaseDemo) {
        streamingTask?.cancel()
        outputPollTask?.cancel()
        clearStreamedSections()
        currentDemo = demo
        editableFiles = demo.files
        selectedFileIndex = max(demo.files.count - 1, 0)
        presentationStyle = demo.preferredStyle
        chatFollowUps = []
        stdoutLines = []
        streaming = StreamingTelemetry()
        appendEvent(.system, "Loaded \(demo.title) (\(demo.files.count) \(demo.files.count == 1 ? "file" : "files"))")
        endConversation()
        if let script = demo.agent {
            beginConversation(script, prompt: demo.chatPrompt)
        } else if demo.autoStreamOnSelect {
            replayStreaming()
        } else {
            compileAndRun(files: demo.files)
        }
    }

    public func recompileEditedFiles() {
        streamingTask?.cancel()
        clearStreamedSections()
        streaming = StreamingTelemetry()
        compileAndRun(files: editableFiles)
    }

    public func resetSession() {
        guard let demo = currentDemo else { return }
        clearStreamedSections()
        editableFiles = demo.files
        selectedFileIndex = max(demo.files.count - 1, 0)
        chatFollowUps = []
        stdoutLines = []
        streaming = StreamingTelemetry()
        endConversation()
        if let script = demo.agent {
            beginConversation(script, prompt: demo.chatPrompt)
        } else {
            compileAndRun(files: demo.files)
        }
    }

    public func applyCapabilityToggles() {
        streamingTask?.cancel()
        clearStreamedSections()
        compileAndRun(files: editableFiles)
    }

    public func updateFileContent(_ content: String, at index: Int) {
        guard editableFiles.indices.contains(index) else { return }
        let existing = editableFiles[index]
        editableFiles[index] = existing.withContent(content)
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
        clearStreamedSections()
        _ = session?.close()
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

        let compiler = StreamingCompiler(libraries: libraries, entryName: entry.name, manifest: toolbox?.manifest)
        let lines = entry.content.split(separator: "\n", omittingEmptySubsequences: false).map { String($0) + "\n" }

        streamingTask = Task { @MainActor in
            var mountedReady = false
            var mountedSectionCount = 0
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
                    let sections = progress.declaredNames.filter { $0.hasSuffix("Section") }
                    if !mountedReady, sections.count > mountedSectionCount {
                        let newlyCompleted = Array(sections.dropFirst(mountedSectionCount))
                        var appendedAny = false
                        for sectionName in newlyCompleted {
                            if let item = mountStreamedSection(
                                source: compiler.source,
                                prefixBytes: progress.completePrefixBytes,
                                sectionName: sectionName,
                                libraries: libraries,
                                entryName: entry.name
                            ) {
                                withAnimation(.spring(duration: 0.42, bounce: 0.16)) {
                                    streamedSections.append(item)
                                }
                                appendedAny = true
                            }
                        }
                        if appendedAny {
                            mountedSectionCount = sections.count
                            if streaming.readyAtBytes == nil {
                                streaming.readyAtBytes = progress.completePrefixBytes
                            }
                            streaming.status = "Rendered \(sections.count) \(sections.count == 1 ? "section" : "sections"): \(sections.joined(separator: " → "))"
                            appendEvent(.stream, "Animated section (\(sections.count)): \(newlyCompleted.joined(separator: ", ")) at \(progress.completePrefixBytes)/\(totalBytes) bytes")
                        }
                    } else {
                        streaming.status = "Parsed \(progress.declaredNames.joined(separator: ", "))"
                    }
                case .ready(let compiled, let progress):
                    streaming.streamedBytes = progress.totalBytes
                    streaming.declaredNames = progress.declaredNames
                    if !mountedReady {
                        mountedReady = true
                        streaming.readyAtBytes = streaming.readyAtBytes ?? progress.completePrefixBytes
                        streaming.status = "ContentView ready at \(progress.completePrefixBytes)/\(totalBytes) bytes!"
                        appendEvent(.stream, "Mounted final ContentView at \(progress.completePrefixBytes)/\(totalBytes) bytes")
                        withAnimation(.easeInOut(duration: 0.22)) {
                            clearStreamedSections()
                            mount(compiled: compiled)
                        }
                    }
                case .failed(let diags):
                    diagnostics = diags
                    streaming.isStreaming = false
                    streaming.status = "Streaming rejected (\(diags.count) diagnostics)"
                    return
                }
                try? await Task.sleep(for: .milliseconds(22))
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

    private func clearStreamedSections() {
        for sectionSession in streamedSessions {
            _ = sectionSession.close()
        }
        streamedSessions = []
        streamedSections = []
    }

    private func mountStreamedSection(
        source: String,
        prefixBytes: Int,
        sectionName: String,
        libraries: [SourceFile],
        entryName: String
    ) -> StreamedSectionItem? {
        let utf8 = source.utf8
        guard prefixBytes > 0, prefixBytes <= utf8.count else { return nil }
        let prefix = String(decoding: utf8.prefix(prefixBytes), as: UTF8.self)
        let wrapper = """
        \(prefix)

        struct ContentView: View {
            var body: some View {
                \(sectionName)()
            }
        }
        """
        let files = libraries + [SourceFile(name: entryName, content: wrapper, isLibrary: false)]
        guard case .compiled(let program) = compileProgram(files: files) else { return nil }
        let sectionSession = ProgramSession(
            program,
            network: buildNetworkAccess(),
            capabilities: buildCapabilities(),
            lazyRows: .onDemand,
            chrome: .contained
        )
        guard let sectionModel = sectionSession.makeProgramModel() else {
            _ = sectionSession.close()
            return nil
        }
        streamedSessions.append(sectionSession)
        return StreamedSectionItem(id: sectionName, model: sectionModel)
    }

    private func compileAndRun(files: [SourceFile]) {
        outputPollTask?.cancel()
        let timed = compileProgramTimed(files: files, manifest: toolbox?.manifest)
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

        let newModel = newSession.makeProgramModel()
        runtimeFailure = newSession.failure
        session = newSession
        model = newModel
        if newModel != nil {
            startOutputPolling(for: newSession)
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

        if let toolbox {
            let granted = toolbox.capabilities()
            return CapabilityAccess(
                location: locationAccess,
                hostData: grantHostData ? granted.hostData : .none,
                host: grantHostActions ? granted.host : .none,
                manifest: granted.manifest
            )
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
            answerFollowUp(text, at: chatFollowUps.count - 1)
        case .emit(let name, let payload):
            appendEvent(.emit, "\(name) → \(payload)")
            if name == "replay-stream" {
                replayStreaming()
            }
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

    private func beginConversation(_ script: AgentScript, prompt: String) {
        _ = session?.close()
        session = nil
        model = nil
        diagnostics = []
        runtimeFailure = nil
        do {
            let toolbox = try script.toolbox(
                approve: { [weak self] call in await self?.askForApproval(of: call) ?? false },
                onAction: { [weak self] action in
                    Task { @MainActor in self?.handleHostAction(action) }
                }
            )
            let model = ScriptedAgentModel(replies: script.replies, chunkLength: 48, pause: .milliseconds(12))
            self.toolbox = toolbox
            conversation = AgentConversation(model: model, toolbox: toolbox)
        } catch {
            appendEvent(.agent, "The demo is not set up correctly: \(error)")
            return
        }
        streaming.isStreaming = true
        streaming.status = "The scripted model is answering"
        ask(prompt, card: nil) { [weak self] text in self?.agentText += text }
    }

    private func endConversation() {
        agentTask?.cancel()
        agentTask = nil
        pendingApproval?.decide(false)
        toolbox = nil
        conversation = nil
        agentText = ""
        agentAnswers = [:]
    }

    private func answerFollowUp(_ text: String, at index: Int) {
        guard conversation != nil else { return }
        let report = CardReport(state: session?.stateSnapshot() ?? StateSnapshot(), failure: session?.failure?.message)
        appendEvent(.agent, "Sent the question with the card's state: \(report.state.json.text())")
        ask(text, card: report) { [weak self] piece in self?.agentAnswers[index, default: ""] += piece }
    }

    private func ask(_ text: String, card: CardReport?, onText: @escaping @MainActor (String) -> Void) {
        guard let conversation else { return }
        agentTask?.cancel()
        agentTask = Task { @MainActor [weak self] in
            var shownSource: String?
            do {
                for try await update in conversation.send(text, card: card) {
                    guard let self, !Task.isCancelled else { return }
                    switch update {
                    case .text(let piece):
                        onText(piece)
                    case .card(let card):
                        streaming.streamedBytes = card.source.utf8.count
                        streaming.status = card.isComplete ? "Card ready" : "Showing the card while it streams"
                        guard card.source.trimmingCharacters(in: .whitespacesAndNewlines) != shownSource else { continue }
                        shownSource = card.source.trimmingCharacters(in: .whitespacesAndNewlines)
                        withAnimation(.easeInOut(duration: 0.22)) { mount(compiled: card.program) }
                    case .repairing(let attempt, let problems):
                        appendEvent(.agent, "Asked for repair \(attempt): \(problems.first?.item ?? "")")
                    case .cardFailed(let problems):
                        appendEvent(.agent, "The card did not compile: \(problems.first?.item ?? "")")
                        guard shownSource != nil else { continue }
                        _ = session?.close()
                        session = nil
                        model = nil
                    }
                }
            } catch {
                self?.appendEvent(.agent, "The answer stopped: \(error)")
            }
            guard !Task.isCancelled else { return }
            self?.streaming.isStreaming = false
        }
    }

    func askForApproval(of call: HostCall) async -> Bool {
        let id = UUID()
        let description = toolbox?.manifest.actions[call.name]?.description ?? call.name
        let isApproved = await withTaskCancellationHandler {
            await withCheckedContinuation { continuation in
                pendingApproval?.decide(false)
                guard !Task.isCancelled else {
                    continuation.resume(returning: false)
                    return
                }
                pendingApproval = PendingApproval(id: id, title: description, call: call) { [weak self] decision in
                    guard self?.pendingApproval?.id == id else { return }
                    self?.pendingApproval = nil
                    continuation.resume(returning: decision)
                }
            }
        } onCancel: {
            Task { @MainActor [weak self] in
                guard let pending = self?.pendingApproval, pending.id == id else { return }
                pending.decide(false)
            }
        }
        appendEvent(.call, "\(call.name) \(isApproved ? "approved" : "declined"): \(call.input.text())")
        return isApproved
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

struct PendingApproval: Identifiable {
    static let readingTime = Duration.milliseconds(600)

    let id: UUID
    let shownAt = ContinuousClock.now
    let title: String
    let call: HostCall
    let decide: @MainActor (Bool) -> Void

    var canBeApprovedAt: ContinuousClock.Instant { shownAt + Self.readingTime }

    @MainActor
    func approve(at time: ContinuousClock.Instant = .now) {
        guard time >= canBeApprovedAt else { return }
        decide(true)
    }

    var details: [(name: String, value: String)] {
        (call.input.object ?? [:]).sorted { $0.key < $1.key }.map { ($0.key, $0.value.string ?? $0.value.text()) }
    }
}
