import SwiftUI

struct Row: View {
    @State private var showing = false

    var body: some View {
        Button("Show \(showing)") { showing = true }
            .navigationDestination(isPresented: $showing) {
                Text("Detail").onAppear { print("appear detail") }
            }
            .onChange(of: showing) { print("showing \(showing)") }
    }
}

struct ContentView: View {
    var body: some View {
        List { Row() }
            .frame(width: 320, height: 200)
    }
}
