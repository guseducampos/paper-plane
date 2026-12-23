import Foundation

public enum HostData {
    public enum Failure: Error, Equatable, LocalizedError {
        case denied
        case unavailable

        public var errorDescription: String? {
            switch self {
            case .denied: "Host data access was denied."
            case .unavailable: "The requested host data is unavailable."
            }
        }
    }

    @MainActor
    public static func read(_ key: String) async throws -> Data {
        try await HostDataFixture.read(key)
    }

    @MainActor
    public static func text(_ key: String) async throws -> String {
        try await HostDataFixture.text(key)
    }

    @MainActor
    public static func next(_ key: String) async throws -> Data {
        try await HostDataFixture.next(key)
    }
}
