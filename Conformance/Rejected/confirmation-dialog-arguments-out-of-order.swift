import SwiftUI

struct ContentView: View {
    @State private var showing = false
    var body: some View {
        Text("a")
            .confirmationDialog("Pick", titleVisibility: .visible, isPresented: $showing) {
                Button("Red") { }
            }
    }
}
