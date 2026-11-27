import SwiftUI
import Capabilities

if let fix = try? await Location.current() {
    print(fix)
}
print("done")
