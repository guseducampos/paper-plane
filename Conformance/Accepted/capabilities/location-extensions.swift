import SwiftUI
import Capabilities

extension Location.Fix {
    var summary: String {
        "\(coordinate.latitude), \(coordinate.longitude)"
    }

    static let precise = 10.0

    func isPrecise(within limit: Double) -> Bool {
        horizontalAccuracy <= limit
    }
}

extension Location.Failure {
    var shortName: String {
        self == .denied ? "no access" : "no fix"
    }
}

let fix = try await Location.current()
print(fix.summary)
print(fix.isPrecise(within: Location.Fix.precise), fix.isPrecise(within: 1))
print(Location.Failure.denied.shortName, Location.Failure.unavailable.shortName)
