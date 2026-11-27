import SwiftUI
import Capabilities

for try await update in Location.updates {
    print(update.coordinate.latitude)
}
