import SwiftUI

struct Inner: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Button("Dismiss inner") { dismiss() }
            .onAppear { print("appear inner") }
            .onDisappear { print("disappear inner") }
    }
}

struct Outer: View {
    @State private var showingInner = false

    var body: some View {
        VStack(spacing: 6) {
            Text("Outer, inner \(showingInner)")
            Button("Show inner") { showingInner = true }
        }
        .navigationDestination(isPresented: $showingInner) {
            Inner()
        }
        .onChange(of: showingInner) { print("inner \(showingInner)") }
        .onAppear { print("appear outer") }
        .onDisappear { print("disappear outer") }
    }
}

struct ContentView: View {
    @State private var showingOuter = false

    var body: some View {
        NavigationStack {
            Button("Show outer") { showingOuter = true }
                .navigationDestination(isPresented: $showingOuter) {
                    Outer()
                }
                .onAppear { print("appear root") }
                .onDisappear { print("disappear root") }
        }
        .onChange(of: showingOuter) { print("outer \(showingOuter)") }
        .frame(width: 320, height: 200)
    }
}
