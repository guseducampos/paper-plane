import SwiftUI
import Capabilities

struct ContentView: View {
    @State private var status = "idle"

    var body: some View {
        VStack(spacing: 12) {
            Text(status)
            Button("Locate") {
                Task {
                    status = "asking"
                    let fix = try? await Location.current()
                    status = fix == nil ? "refused" : "located"
                }
            }
        }
        .padding()
        .onChange(of: status) { old, new in
            print(old, "->", new)
        }
    }
}
