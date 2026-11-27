import SwiftUI
import Capabilities

struct Visit {
    let name: String
    let fix: Location.Fix
}

@MainActor
func locate() async throws -> Location.Fix {
    try await Location.current()
}

func distanceInDegrees(from first: Location.Coordinate, to second: Location.Coordinate) -> Double {
    abs(first.latitude - second.latitude) + abs(first.longitude - second.longitude)
}

let fix = try await Location.current()
print(fix.coordinate.latitude, fix.coordinate.longitude)
print(fix.horizontalAccuracy)
print(fix.timestamp)
print(fix.timestamp.timeIntervalSince1970)
print(fix.coordinate.latitude.formatted(.number.precision(.fractionLength(2))))

let again = try await locate()
print(again == fix, again.coordinate == fix.coordinate, again != fix)
print(distanceInDegrees(from: fix.coordinate, to: again.coordinate))

var fixes: [Location.Fix] = [fix, again]
fixes.append(try await Location.current())
print(fixes.count, fixes.map(\.coordinate.latitude))
print(fixes.sorted { $0.horizontalAccuracy < $1.horizontalAccuracy }.first?.horizontalAccuracy ?? -1)
print(fixes.allSatisfy { $0 == fix })
print(fixes.contains(fix), fixes.firstIndex(of: fix) ?? -1)

let visit = Visit(name: "Office", fix: fix)
print(visit.name, visit.fix.coordinate.latitude)

var latest: Location.Fix? = nil
print(latest == nil)
latest = fix
if let latest {
    print("latest", latest.timestamp.timeIntervalSince1970)
}
print(latest?.coordinate.longitude ?? 0)

let coordinate = fix.coordinate
var copy = coordinate
copy = again.coordinate
print(copy == coordinate)

let byAccuracy = Dictionary(grouping: fixes) { $0.horizontalAccuracy }
print(byAccuracy.count)
