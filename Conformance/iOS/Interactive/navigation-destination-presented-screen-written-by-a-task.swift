import SwiftUI

struct Detail: View {
    @State private var phase = "Waiting"

    var body: some View {
        Text(phase)
            .task {
                try? await Task.sleep(for: .milliseconds(20))
                phase = "Done"
            }
    }
}

struct ContentView: View {
    @State private var showing = false

    var body: some View {
        NavigationStack {
            Button("Show") { showing = true }
                .navigationDestination(isPresented: $showing) { Detail() }
        }
        .frame(width: 320, height: 200)
    }
}
