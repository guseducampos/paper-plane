import SwiftUI
import Capabilities

var fix = try await Location.current()
fix.horizontalAccuracy = 3
print(fix.horizontalAccuracy)
