import SwiftUI
import Capabilities

Task {
    _ = try? await Location.current()
    print("A")
}
Task {
    print("B")
}
try await Task.sleep(for: .milliseconds(100))
print("done")
