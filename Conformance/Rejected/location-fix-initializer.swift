import SwiftUI
import Capabilities

let fix = try await Location.current()
let moved = Location.Fix(coordinate: fix.coordinate, horizontalAccuracy: 1, timestamp: fix.timestamp)
print(moved.horizontalAccuracy)
