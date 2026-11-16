import SwiftUI

struct ContentView: View {
    @State private var shows = false
    @State private var rounds = 0

    var body: some View {
        Text("Rounds \(rounds)")
            .sheet(isPresented: $shows) {
                Text("Sheet \(rounds)")
            }
            .task {
                while !Task.isCancelled && rounds < 30 {
                    shows = true
                    try? await Task.sleep(for: .milliseconds(80))
                    shows = false
                    rounds += 1
                    try? await Task.sleep(for: .milliseconds(80))
                }
            }
    }
}
