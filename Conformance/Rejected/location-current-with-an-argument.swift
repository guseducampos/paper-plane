import SwiftUI
import Capabilities

let fix = try await Location.current(timeout: 3)
print(fix.horizontalAccuracy)
