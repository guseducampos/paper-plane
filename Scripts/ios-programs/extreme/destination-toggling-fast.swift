import SwiftUI

struct ContentView: View {
    @State private var showing = false
    @State private var rounds = 0

    var body: some View {
        NavigationStack {
            Text("Rounds \(rounds)")
                .navigationDestination(isPresented: $showing) {
                    Text("Shown \(rounds)")
                }
        }
        .task {
            while !Task.isCancelled && rounds < 200 {
                showing.toggle()
                rounds += 1
                try? await Task.sleep(for: .milliseconds(10))
            }
        }
    }
}
