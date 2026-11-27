import SwiftUI
import Capabilities

let fix = try Location.current()
print(fix.coordinate.latitude)
