import SwiftUI
import Capabilities

let located = Task {
    do {
        _ = try await Location.current()
        print("located")
    } catch is CancellationError {
        print("cancelled")
    } catch {
        print("failed")
    }
}
Task {
    located.cancel()
}
try await Task.sleep(for: .milliseconds(100))
print("done")
