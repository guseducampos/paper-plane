import SwiftUI

struct ContentView: View {
    @State private var enabled = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 6) {
                NavigationLink("Go", value: 1)
                Button("Enable") { enabled = true }
                if enabled {
                    Text("Destinations on")
                        .navigationDestination(for: Int.self) { number in
                            Text("Screen \(number)")
                                .onAppear { print("appear \(number)") }
                        }
                }
            }
        }
        .frame(width: 320, height: 200)
    }
}
