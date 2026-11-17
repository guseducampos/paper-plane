import SwiftUI

struct Detail: View {
    let name: String
    @State private var taps = 0

    var body: some View {
        VStack(spacing: 8) {
            Text("Detail for \(name)")
            Text("Taps: \(taps)")
            Button("Tap") {
                taps += 1
                print("tap \(taps) in \(name)")
            }
        }
        .padding()
        .onAppear { print("appear \(name)") }
        .onDisappear { print("disappear \(name)") }
        .navigationTitle(name)
    }
}

struct ContentView: View {
    @State private var visits = 0

    var body: some View {
        NavigationStack {
            VStack(spacing: 8) {
                Text("Visits: \(visits)")
                NavigationLink("Open Ada", destination: {
                    Detail(name: "Ada")
                })
                Button("Count") { visits += 1 }
            }
            .padding()
            .onAppear { print("root appear") }
            .onDisappear { print("root disappear") }
            .navigationTitle("Root")
        }
    }
}
