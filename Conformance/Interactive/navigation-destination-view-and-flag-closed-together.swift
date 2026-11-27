import SwiftUI

struct Holder: View {
    @Binding var shows: Bool

    var body: some View {
        Text("Holder")
            .navigationDestination(isPresented: $shows) {
                Text("Pushed")
                    .onAppear { print("appear pushed") }
                    .onDisappear { print("disappear pushed") }
            }
    }
}

struct ContentView: View {
    @State private var item: Int? = 1
    @State private var shows = false

    var body: some View {
        NavigationStack {
            VStack(spacing: 6) {
                Button("Show") { shows = true }
                Button("Close both") {
                    item = nil
                    shows = false
                }
                if item != nil {
                    Holder(shows: $shows)
                }
            }
        }
        .onChange(of: shows) { print("shows \(shows)") }
        .frame(width: 320, height: 200)
    }
}
