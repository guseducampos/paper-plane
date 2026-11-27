import SwiftUI
import Capabilities

let fix = try await Location.current()
let seen: Set<Location.Coordinate> = [fix.coordinate]
print(seen.count)
