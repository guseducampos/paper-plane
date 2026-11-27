import SwiftUI
import Capabilities

let fix = await Location.current()
print(fix.coordinate.latitude)
