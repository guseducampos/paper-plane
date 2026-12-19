import Foundation

enum HostDataFixture {
    static let environmentKey = "PAPER_PLANE_HOST_DATA_FIXTURE"

    enum Answer: Equatable {
        case denied
        case unavailable
        case pending
        case values([String: String])
    }

    static func parse(_ text: String) -> Answer? {
        switch text {
        case "denied": return .denied
        case "unavailable": return .unavailable
        case "pending": return .pending
        default: break
        }
        guard let raw = text.data(using: .utf8),
              let decoded = try? JSONDecoder().decode([String: String].self, from: raw) else {
            return nil
        }
        return .values(decoded)
    }

    @MainActor
    static func read(_ key: String) async throws -> Data {
        let value = try await text(key)
        return Data(value.utf8)
    }

    @MainActor
    static func text(_ key: String) async throws -> String {
        await Task.yield()
        try Task.checkCancellation()
        switch parse(ProcessInfo.processInfo.environment[environmentKey] ?? "denied") {
        case .denied?:
            throw HostData.Failure.denied
        case .unavailable?, nil:
            throw HostData.Failure.unavailable
        case .pending?:
            try await Task.sleep(for: .seconds(86_400))
            throw HostData.Failure.unavailable
        case .values(let entries)?:
            guard let found = entries[key] else {
                throw HostData.Failure.unavailable
            }
            return found
        }
    }
}
