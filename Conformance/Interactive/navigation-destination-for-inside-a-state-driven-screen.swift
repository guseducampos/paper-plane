import SwiftUI

struct ContentView: View {
    @State private var showing = false

    var body: some View {
        NavigationStack {
            Button("Show") { showing = true }
                .navigationDestination(isPresented: $showing) {
                    Text("Shown")
                        .navigationDestination(for: Int.self) { n in Text("\(n)") }
                        .onAppear { print("appear shown") }
                }
        }
        .frame(width: 320, height: 200)
    }
}
