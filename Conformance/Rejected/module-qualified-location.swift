import SwiftUI
import Capabilities

let fix = try await Capabilities.Location.current()
print(fix.coordinate.latitude)
