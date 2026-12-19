import Foundation

enum LocationFixture {
    static let environmentKey = "PAPER_PLANE_LOCATION_FIXTURE"

    enum Answer: Equatable {
        case denied
        case unavailable
        case pending
        case fix(latitude: Double, longitude: Double, horizontalAccuracy: Double, secondsSince1970: Double)
    }

    static func parse(_ text: String) -> Answer? {
        switch text {
        case "denied": return .denied
        case "unavailable": return .unavailable
        case "pending": return .pending
        default: break
        }
        let fields = text.split(separator: ",", omittingEmptySubsequences: false).map { Double($0.trimmingCharacters(in: .whitespaces)) }
        guard fields.count == 4, let latitude = fields[0], let longitude = fields[1], let accuracy = fields[2], let seconds = fields[3],
              latitude.isFinite, abs(latitude) <= 90, longitude.isFinite, abs(longitude) <= 180,
              accuracy.isFinite, accuracy >= 0, seconds.isFinite, abs(seconds) <= 1e11 else {
            return nil
        }
        return .fix(latitude: latitude, longitude: longitude, horizontalAccuracy: accuracy, secondsSince1970: seconds)
    }

    @MainActor
    static func answer() async throws -> Location.Fix {
        await Task.yield()
        try Task.checkCancellation()
        switch parse(ProcessInfo.processInfo.environment[environmentKey] ?? "denied") {
        case .denied?:
            throw Location.Failure.denied
        case .unavailable?, nil:
            throw Location.Failure.unavailable
        case .pending?:
            try await Task.sleep(for: .seconds(86_400))
            throw Location.Failure.unavailable
        case .fix(let latitude, let longitude, let accuracy, let seconds)?:
            return Location.Fix(
                coordinate: Location.Coordinate(latitude: latitude, longitude: longitude),
                horizontalAccuracy: accuracy,
                timestamp: Date(timeIntervalSince1970: seconds)
            )
        }
    }
}
