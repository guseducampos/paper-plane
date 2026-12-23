import Foundation

enum HostFixture {
    static let environmentKey = "PAPER_PLANE_HOST_FIXTURE"

    enum Answer: Equatable {
        case denied
        case unavailable
        case pending
        case allow
        case replies([String: String])
    }

    static func parse(_ text: String) -> Answer? {
        switch text {
        case "denied": return .denied
        case "unavailable": return .unavailable
        case "pending": return .pending
        case "allow": return .allow
        default: break
        }
        guard let replies = try? JSONDecoder().decode([String: String].self, from: Data(text.utf8)) else { return nil }
        return .replies(replies)
    }

    @MainActor
    static func perform() async throws {
        _ = try await replies()
    }

    @MainActor
    static func reply(to action: String) async throws -> Data {
        guard let reply = try await replies()[action] else { throw Host.Failure.unavailable }
        return Data(reply.utf8)
    }

    @MainActor
    private static func replies() async throws -> [String: String] {
        await Task.yield()
        try Task.checkCancellation()
        switch parse(ProcessInfo.processInfo.environment[environmentKey] ?? "denied") {
        case .denied?:
            throw Host.Failure.denied
        case .unavailable?, nil:
            throw Host.Failure.unavailable
        case .pending?:
            try await Task.sleep(for: .seconds(86_400))
            throw Host.Failure.unavailable
        case .allow?:
            return [:]
        case .replies(let replies)?:
            return replies
        }
    }
}
