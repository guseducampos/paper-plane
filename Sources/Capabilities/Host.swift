import Foundation

public enum Host {
    public enum Failure: Error, Equatable, LocalizedError {
        case denied
        case unavailable

        public var errorDescription: String? {
            switch self {
            case .denied: "Host action access was denied."
            case .unavailable: "The host action is unavailable."
            }
        }
    }

    @MainActor
    public static func sendPrompt(_ prompt: String) async throws {
        try await HostFixture.perform()
    }

    @MainActor
    public static func emit(_ action: String, payload: String) async throws {
        try await HostFixture.perform()
    }

    @MainActor
    public static func copy(_ text: String) async throws {
        try await HostFixture.perform()
    }

    @MainActor
    public static func call(_ action: String, payload: Data) async throws -> Data {
        try await HostFixture.reply(to: action)
    }
}

public typealias HostFailure = Host.Failure
