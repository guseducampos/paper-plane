import SwiftUI

struct Detail: View {
    let name: String
    @State private var taps = 0

    var body: some View {
        VStack(spacing: 12) {
            Text("Detail for \(name)")
            Text("Taps: \(taps)")
            Button("Tap") {
                taps += 1
                print("tap \(taps) in \(name)")
            }
        }
        .onAppear { print("appear \(name)") }
        .onDisappear { print("disappear \(name)") }
        .navigationTitle(name)
    }
}

struct ContentView: View {
    private let names = ["Ann", "Bea"]

    var body: some View {
        NavigationSplitView {
            List {
                ForEach(names, id: \.self) { name in
                    NavigationLink {
                        Detail(name: name)
                    } label: {
                        Text(name)
                    }
                }
                NavigationLink("Settings", destination: { Text("Settings page") })
            }
            .navigationTitle("People")
        } detail: {
            Text("Select a person")
        }
    }
}
