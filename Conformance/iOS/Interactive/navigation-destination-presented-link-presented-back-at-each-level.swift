import SwiftUI

struct Top: View {
    var body: some View {
        Text("Top")
            .onAppear { print("appear top") }
            .onDisappear { print("disappear top") }
    }
}

struct Linked: View {
    @State private var showingTop = false

    var body: some View {
        Button("Show top") { showingTop = true }
            .navigationDestination(isPresented: $showingTop) {
                Top()
            }
            .onChange(of: showingTop) { print("top \(showingTop)") }
            .onAppear { print("appear linked") }
            .onDisappear { print("disappear linked") }
    }
}

struct Middle: View {
    var body: some View {
        NavigationLink("Deeper") { Linked() }
            .onAppear { print("appear middle") }
            .onDisappear { print("disappear middle") }
    }
}

struct ContentView: View {
    @State private var showingMiddle = false

    var body: some View {
        NavigationStack {
            Button("Show middle") { showingMiddle = true }
                .navigationDestination(isPresented: $showingMiddle) {
                    Middle()
                }
                .onAppear { print("appear root") }
                .onDisappear { print("disappear root") }
        }
        .onChange(of: showingMiddle) { print("middle \(showingMiddle)") }
        .frame(width: 320, height: 200)
    }
}
