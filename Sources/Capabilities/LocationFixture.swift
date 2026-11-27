import Foundation

enum LocationFixture {
    static let environmentKey = "DUI_LOCATION_FIXTURE"

    @MainActor
    static func answer() async throws -> Location.Fix {
        try Task.checkCancellation()
        switch ProcessInfo.processInfo.environment[environmentKey] ?? "denied" {
        case "denied":
            throw Location.Failure.denied
        case "unavailable":
            throw Location.Failure.unavailable
        case "pending":
            try await Task.sleep(for: .seconds(86_400))
            throw Location.Failure.unavailable
        case let text:
            guard let fix = fix(from: text) else { throw Location.Failure.unavailable }
            return fix
        }
    }

    private static func fix(from text: String) -> Location.Fix? {
        let numbers = text.split(separator: ",").compactMap { Double($0.trimmingCharacters(in: .whitespaces)) }
        guard numbers.count == 4 else { return nil }
        return Location.Fix(
            coordinate: Location.Coordinate(latitude: numbers[0], longitude: numbers[1]),
            horizontalAccuracy: numbers[2],
            timestamp: Date(timeIntervalSince1970: numbers[3])
        )
    }
}
