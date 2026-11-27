import SwiftUI

let fix = try await Location.current()
print(fix.coordinate.latitude)
