import SwiftUI
import Capabilities

let heading = try await Location.heading()
print(heading)
