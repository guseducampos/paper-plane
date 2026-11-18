import SwiftUI

struct Reading: View {
    let width: Double

    var body: some View {
        Text("child \(Int(width))")
            .onAppear { print("child appeared at", width) }
    }
}

struct ContentView: View {
    @State private var changes = 0
    @State private var presses = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Button("Press \(presses)") {
                presses += 1
            }
            GeometryReader { proxy in
                VStack(alignment: .leading) {
                    Text("changes \(changes)")
                        .onChange(of: proxy.size.width) { changes += 1 }
                        .onAppear { print("appeared at", proxy.size.width) }
                        .task { print("task at", proxy.size.height) }
                    Reading(width: proxy.size.width)
                }
            }
            .frame(width: 200, height: 100)
        }
    }
}
