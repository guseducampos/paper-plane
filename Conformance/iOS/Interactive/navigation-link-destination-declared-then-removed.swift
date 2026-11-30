import SwiftUI

struct ContentView: View {
    @State private var enabled = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 6) {
                NavigationLink(value: 1) {
                    Text("Go")
                        .onAppear { print("appear label") }
                        .onDisappear { print("disappear label") }
                }
                Button(enabled ? "Disable" : "Enable") { enabled.toggle() }
                Text(enabled ? "Destinations on" : "Destinations off")
                if enabled {
                    Color.clear
                        .frame(width: 1, height: 1)
                        .navigationDestination(for: Int.self) { number in
                            Text("Screen \(number)")
                                .onAppear { print("appear \(number)") }
                                .onDisappear { print("disappear \(number)") }
                        }
                }
            }
        }
        .frame(width: 320, height: 200)
    }
}
