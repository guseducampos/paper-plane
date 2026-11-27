import SwiftUI
import Capabilities

Task {
    print("first asks")
    let fix = try? await Location.current()
    print("first answered", fix == nil)
}
Task {
    print("second asks")
    let fix = try? await Location.current()
    print("second answered", fix == nil)
}
Task {
    print("third runs")
}
try await Task.sleep(for: .milliseconds(100))
print("done")
