import SwiftUI

struct ContentView: View {
    var body: some View {
        NavigationStack {
            VStack {
                NavigationLink("Push") {
                    Back()
                }
                List {
                    ForEach(0..<3) { row in
                        Text("Row \(row)")
                            .onAppear { print("row appear \(row)") }
                            .onDisappear { print("row disappear \(row)") }
                    }
                }
            }
        }
    }
}

struct Back: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Button("Pop") { dismiss() }
    }
}
