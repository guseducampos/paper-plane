import SwiftUI

struct Second: View {
    @Binding var first: Bool

    var body: some View {
        VStack(spacing: 6) {
            Text("Second")
            Button("Hide first") { first = false }
        }
        .onAppear { print("appear second") }
        .onDisappear { print("disappear second") }
    }
}

struct First: View {
    @Binding var first: Bool
    @State private var second = false

    var body: some View {
        VStack(spacing: 6) {
            Text("First, second \(second)")
            Button("Show second") { second = true }
        }
        .navigationDestination(isPresented: $second) { Second(first: $first) }
        .onChange(of: second) { print("second \(second)") }
        .onAppear { print("appear first") }
        .onDisappear { print("disappear first") }
    }
}

struct ContentView: View {
    @State private var first = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 6) {
                Text("Root, first \(first)")
                Button("Show first") { first = true }
            }
            .navigationDestination(isPresented: $first) { First(first: $first) }
        }
        .onChange(of: first) { print("first \(first)") }
        .frame(width: 320, height: 200)
    }
}
