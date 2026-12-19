import Foundation

enum HostFixture {
    static let environmentKey = "PAPER_PLANE_HOST_FIXTURE"

    enum Answer: Equatable {
        case denied
        case unavailable
        case pending
        case allow
    }

    static func parse(_ text: String) -> Answer? {
        switch text {
        case "denied": return .denied
        case "unavailable": return .unavailable
        case "pending": return .pending
        case "allow": return .allow
        default: return nil
        }
    }

    @MainActor
    static func perform() async throws {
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
            return
        }
    }
}
