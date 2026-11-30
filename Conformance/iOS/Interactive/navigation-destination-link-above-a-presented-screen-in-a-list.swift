import SwiftUI

struct Rows: View {
    var body: some View {
        List {
            NavigationLink("First row") {
                Text("First screen")
                    .onAppear { print("appear first") }
                    .onDisappear { print("disappear first") }
            }
            NavigationLink("Second row") {
                Text("Second screen")
                    .onAppear { print("appear second") }
                    .onDisappear { print("disappear second") }
            }
        }
        .onAppear { print("appear rows") }
        .onDisappear { print("disappear rows") }
    }
}

struct ContentView: View {
    @State private var showing = false

    var body: some View {
        NavigationStack {
            Button("Show rows") { showing = true }
                .navigationDestination(isPresented: $showing) {
                    Rows()
                }
        }
        .onChange(of: showing) { print("rows \(showing)") }
        .frame(width: 320, height: 400)
    }
}
