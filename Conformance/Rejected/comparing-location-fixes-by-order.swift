import SwiftUI
import Capabilities

let first = try await Location.current()
let second = try await Location.current()
print(first < second)
