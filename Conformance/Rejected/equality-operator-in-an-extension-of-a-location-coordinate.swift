import SwiftUI
import Capabilities

extension Location.Coordinate {
    static func == (lhs: Location.Coordinate, rhs: Location.Coordinate) -> Bool {
        lhs.latitude != rhs.latitude
    }
}

let fix = try await Location.current()
print(fix.coordinate == fix.coordinate, fix.coordinate != fix.coordinate)
