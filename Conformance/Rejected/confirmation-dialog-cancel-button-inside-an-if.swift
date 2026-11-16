import SwiftUI

struct ContentView: View {
    @State private var showing = true
    @State private var canCancel = true
    var body: some View {
        Text("a")
            .confirmationDialog("Pick", isPresented: $showing) {
                Button("Red") { }
                if canCancel {
                    Button("Stop", role: .cancel) { }
                }
            }
    }
}
