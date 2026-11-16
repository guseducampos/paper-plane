import SwiftUI

struct ContentView: View {
    @State private var count = 0
    @State private var showsSheet = false
    @State private var asks = false

    var body: some View {
        VStack(spacing: 8) {
            Text("Count \(count)")
            Button("Add") { count += 1 }
            Button("Reset") {
                count = 0
                print("reset while \(showsSheet) \(asks)")
            }
        }
        .padding()
        .sheet(isPresented: $showsSheet, onDismiss: { print("never dismissed") }) {
            Text("Sheet \(count)")
        }
        .alert("Count is \(count)", isPresented: $asks) {
            Button("OK") { }
        }
        .onChange(of: count) { print("count \(count)") }
    }
}
