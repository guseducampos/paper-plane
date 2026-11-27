import SwiftUI

struct Leaf: View {
    let name: String

    var body: some View {
        Text("Leaf \(name)")
            .onAppear { print("appear leaf \(name)") }
    }
}

struct Outside: View {
    @State private var showing = false

    var body: some View {
        VStack(spacing: 6) {
            Text("Outside, showing \(showing)")
            Button("Show outside") { showing = true }
        }
        .navigationDestination(isPresented: $showing) { Leaf(name: "outside") }
        .onChange(of: showing) { print("outside showing \(showing)") }
    }
}

struct OnTheStack: View {
    @State private var showing = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 6) {
                Text("Stack, showing \(showing)")
                Button("Show on stack") { showing = true }
            }
        }
        .navigationDestination(isPresented: $showing) { Leaf(name: "on stack") }
        .onChange(of: showing) { print("on stack showing \(showing)") }
    }
}

struct ContentView: View {
    var body: some View {
        VStack(spacing: 6) {
            Outside()
            OnTheStack()
                .frame(height: 100)
        }
        .frame(width: 320, height: 240)
    }
}
