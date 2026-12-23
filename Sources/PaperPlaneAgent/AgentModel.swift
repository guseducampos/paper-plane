import Foundation

public struct AgentMessage: Sendable, Equatable, Codable {
    public enum Role: String, Sendable, Codable {
        case user
        case assistant
    }

    public var role: Role
    public var text: String

    public init(role: Role, text: String) {
        self.role = role
        self.text = text
    }
}

public struct AgentRequest: Sendable, Equatable {
    public var instructions: String
    public var messages: [AgentMessage]

    public init(instructions: String, messages: [AgentMessage]) {
        self.instructions = instructions
        self.messages = messages
    }
}

public protocol AgentModel: Sendable {
    func reply(to request: AgentRequest) -> AsyncThrowingStream<String, any Error>
}

public final class ScriptedAgentModel: AgentModel, @unchecked Sendable {
    private let lock = NSLock()
    private var remaining: [String]
    private var received: [AgentRequest] = []
    private let chunkLength: Int
    private let pause: Duration

    public init(replies: [String], chunkLength: Int = 24, pause: Duration = .zero) {
        remaining = replies
        self.chunkLength = max(chunkLength, 1)
        self.pause = pause
    }

    public var requests: [AgentRequest] {
        lock.withLock { received }
    }

    public func reply(to request: AgentRequest) -> AsyncThrowingStream<String, any Error> {
        let reply = lock.withLock { () -> String? in
            received.append(request)
            return remaining.isEmpty ? nil : remaining.removeFirst()
        }
        let (length, pause) = (chunkLength, pause)
        return AsyncThrowingStream { continuation in
            guard let reply else {
                continuation.finish(throwing: AgentConversationError.modelHasNoReply)
                return
            }
            let streaming = Task {
                var rest = Substring(reply)
                while !rest.isEmpty {
                    if pause > .zero {
                        do { try await Task.sleep(for: pause) } catch { break }
                    }
                    continuation.yield(String(rest.prefix(length)))
                    rest = rest.dropFirst(length)
                }
                continuation.finish()
            }
            continuation.onTermination = { _ in streaming.cancel() }
        }
    }
}
