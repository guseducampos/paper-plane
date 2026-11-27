import SwiftUI

struct Leaf: View {
    let name: String
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(spacing: 6) {
            Text(name)
            Button("Back from \(name)") { dismiss() }
        }
        .onAppear { print("appear \(name)") }
        .onDisappear { print("disappear \(name)") }
    }
}

struct Shown: View {
    @State private var inner = false

    var body: some View {
        VStack(spacing: 6) {
            Text("Shown, inner \(inner)")
            Button("Inner") { inner = true }
            NavigationLink("Linked") { Leaf(name: "linked") }
        }
        .navigationDestination(isPresented: $inner) { Leaf(name: "inner") }
        .navigationDestination(for: Int.self) { number in Text("Number \(number)") }
        .toolbar {
            ToolbarItem { Text("Tools") }
        }
        .onAppear { print("appear shown") }
    }
}

struct ContentView: View {
    @State private var showing = false

    var body: some View {
        NavigationStack {
            Button("Show") { showing = true }
                .navigationDestination(isPresented: $showing) { Shown() }
                .navigationDestination(for: String.self) { text in Text(text) }
        }
        .frame(width: 320, height: 200)
    }
}
