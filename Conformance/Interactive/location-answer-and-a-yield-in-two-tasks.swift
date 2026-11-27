import SwiftUI
import Capabilities

struct ContentView: View {
    @State private var order: [String] = []

    var body: some View {
        VStack(spacing: 12) {
            Text(order.isEmpty ? "Not started" : order.joined(separator: " then "))
            Button("Start") {
                Task {
                    _ = try? await Location.current()
                    order.append("A")
                    print("A")
                }
                Task {
                    await Task.yield()
                    order.append("B")
                    print("B")
                }
            }
        }
        .padding()
    }
}
