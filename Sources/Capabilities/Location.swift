import Foundation

public enum Location {
    public struct Coordinate: Sendable, Equatable {
        public let latitude: Double
        public let longitude: Double
    }

    public struct Fix: Sendable, Equatable {
        public let coordinate: Coordinate
        public let horizontalAccuracy: Double
        public let timestamp: Date
    }

    public enum Failure: Error, Equatable, LocalizedError {
        case denied
        case unavailable

        public var errorDescription: String? {
            switch self {
            case .denied: "Location access was denied."
            case .unavailable: "The location is unavailable."
            }
        }
    }

    @MainActor
    public static func current() async throws -> Fix {
        try await LocationFixture.answer()
    }
}
