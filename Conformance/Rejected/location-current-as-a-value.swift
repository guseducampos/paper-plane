import SwiftUI
import Capabilities

let locate = Location.current
print(try await locate().horizontalAccuracy)
