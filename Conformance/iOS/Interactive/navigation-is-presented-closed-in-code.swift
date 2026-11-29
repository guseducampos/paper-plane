import SwiftUI

struct ContentView: View {
    @State private var showing = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 6) {
                Text("Root, showing \(showing)")
                Button("Show") { showing = true }
            }
            .navigationDestination(isPresented: $showing) {
                VStack(spacing: 6) {
                    Text("Settings")
                    Button("Close") { showing = false }
                }
            }
        }
        .frame(width: 320, height: 200)
    }
}
