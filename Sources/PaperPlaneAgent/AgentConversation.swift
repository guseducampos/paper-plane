import Engine
import Foundation

public enum AgentConversationError: Error, Sendable, Equatable {
    case answerInProgress
    case replyTooLarge
    case modelHasNoReply
}

public struct AgentCard: Sendable {
    public let program: CompiledProgram
    public let source: String
    public let isComplete: Bool
}

public enum AgentUpdate: Sendable {
    case text(String)
    case card(AgentCard)
    case repairing(attempt: Int, diagnostics: [Diagnostic])
    case cardFailed([Diagnostic])
}

public struct AgentOptions: Sendable, Equatable {
    public var guidance = ""
    public var maximumRepairs = 2
    public var maximumMessages = 40
    public var maximumReplyBytes = 1 << 20

    public init() {}
}

private struct ReceivedReply {
    var prose = ""
    var source: String?
    var compiled: CompileResult?
}

public actor AgentConversation {
    public typealias Updates = AsyncThrowingStream<AgentUpdate, any Error>

    public nonisolated let instructions: AgentInstructions
    public private(set) var messages: [AgentMessage] = []
    private let model: any AgentModel
    private let toolbox: AgentToolbox
    private let options: AgentOptions
    private var currentAnswer: Task<Void, any Error>?

    public init(model: any AgentModel, toolbox: AgentToolbox, options: AgentOptions = AgentOptions()) {
        self.model = model
        self.toolbox = toolbox
        self.options = options
        instructions = AgentInstructions(manifest: toolbox.manifest, guidance: options.guidance)
    }

    public nonisolated func send(_ text: String, card: CardReport? = nil) -> Updates {
        AsyncThrowingStream { continuation in
            let answering = Task {
                do {
                    try await start(text, card: card) { continuation.yield($0) }
                    continuation.finish()
                } catch {
                    continuation.finish(throwing: error)
                }
            }
            continuation.onTermination = { _ in answering.cancel() }
        }
    }

    public func stop() async {
        currentAnswer?.cancel()
        _ = await currentAnswer?.result
    }

    private func start(_ text: String, card: CardReport?, report: @escaping @Sendable (AgentUpdate) -> Void) async throws {
        while let running = currentAnswer {
            guard running.isCancelled else { throw AgentConversationError.answerInProgress }
            _ = await running.result
        }
        try Task.checkCancellation()
        let answering = Task {
            defer { currentAnswer = nil }
            try await answer(text, card: card, report: report)
        }
        currentAnswer = answering
        try await withTaskCancellationHandler {
            try await answering.value
        } onCancel: {
            answering.cancel()
        }
    }

    private func answer(_ text: String, card: CardReport?, report: @Sendable (AgentUpdate) -> Void) async throws {
        let activity = toolbox.takeActivity()
        do {
            let context = cardContext(card, activity: activity)
            let question = AgentMessage(role: .user, text: [context, text].compactMap { $0 }.joined(separator: "\n\n"))
            let reply = try await reply(to: messages + [question], report: report)
            guard !isBlank(reply) else { throw AgentConversationError.modelHasNoReply }
            messages += [question, AgentMessage(role: .assistant, text: reply)]
            messages.removeFirst(messagesOverTheLimit)
        } catch {
            toolbox.restoreActivity(activity)
            throw error
        }
    }

    private var messagesOverTheLimit: Int {
        let excess = max(messages.count - max(options.maximumMessages, 2), 0)
        return excess + excess % 2
    }

    private func reply(to conversation: [AgentMessage], report: @Sendable (AgentUpdate) -> Void) async throws -> String {
        var conversation = conversation
        var prose = ""
        var lastProblems: [Diagnostic] = []
        attempts: for attempt in 0...max(options.maximumRepairs, 0) {
            let isRepair = attempt > 0
            let received = try await read(conversation, streamsProse: !isRepair, report: report)
            if !isRepair { prose = received.prose }
            guard let source = received.source, let compiled = received.compiled else {
                guard isRepair else { return prose }
                report(.cardFailed(lastProblems))
                prose = addedText(received.prose, to: prose, report: report)
                break attempts
            }
            switch compiled {
            case .compiled(let program):
                report(.card(AgentCard(program: program, source: source, isComplete: true)))
                return written(prose, card: source)
            case .rejected(let diagnostics):
                lastProblems = diagnostics
                guard attempt < options.maximumRepairs else {
                    report(.cardFailed(diagnostics))
                    break
                }
                report(.repairing(attempt: attempt + 1, diagnostics: diagnostics))
                conversation.append(AgentMessage(role: .assistant, text: written(received.prose, card: source)))
                conversation.append(AgentMessage(role: .user, text: repairRequest(for: diagnostics, in: source)))
            }
        }
        guard isBlank(prose) else { return prose }
        conversation.append(AgentMessage(role: .assistant, text: "(The card did not compile.)"))
        conversation.append(AgentMessage(role: .user, text: plainTextRequest))
        return try await read(conversation, streamsProse: true, report: report).prose
    }

    private func addedText(_ text: String, to prose: String, report: (AgentUpdate) -> Void) -> String {
        guard !isBlank(text) else { return prose }
        let addition = isBlank(prose) ? text : "\n\n\(text)"
        report(.text(addition))
        return prose + addition
    }

    private func read(_ conversation: [AgentMessage], streamsProse: Bool, report: (AgentUpdate) -> Void) async throws -> ReceivedReply {
        var reply = ReceivedReply()
        var parser = CardReplyParser()
        var receivedBytes = 0
        let compiler = StreamingCompiler(entryName: "Card.swift", manifest: toolbox.manifest)
        func take(_ parts: [CardReplyPart]) {
            for part in parts {
                switch part {
                case .prose(let text):
                    reply.prose += text
                    if streamsProse { report(.text(text)) }
                case .cardStarted:
                    reply.source = ""
                case .code(let code):
                    reply.source? += code
                    guard case .ready(let program, let progress) = compiler.append(code) else { continue }
                    let shown = String(decoding: compiler.source.utf8.prefix(progress.completePrefixBytes), as: UTF8.self)
                    report(.card(AgentCard(program: program, source: shown, isComplete: false)))
                case .cardEnded:
                    reply.compiled = compiler.finish()
                }
            }
        }
        for try await chunk in model.reply(to: AgentRequest(instructions: instructions.text, messages: conversation)) {
            receivedBytes += chunk.utf8.count
            guard receivedBytes <= options.maximumReplyBytes else { throw AgentConversationError.replyTooLarge }
            take(parser.feed(chunk))
        }
        try Task.checkCancellation()
        take(parser.finish())
        return reply
    }

    private func written(_ prose: String, card source: String) -> String {
        let opening = prose.isEmpty || prose.hasSuffix("\n") ? prose : "\(prose)\n"
        return "\(opening)```swift card\n\(source.hasSuffix("\n") ? source : "\(source)\n")```"
    }

    private func isBlank(_ text: String) -> Bool {
        text.allSatisfy(\.isWhitespace)
    }
}
