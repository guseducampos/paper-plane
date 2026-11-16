import SwiftUI

struct ContentView: View {
    @State private var count = 0

    var body: some View {
        VStack(spacing: 12) {
            Text("Count \(count)")
            Button("Add", systemImage: "plus") {
                count += 1
                print("added", count)
            }
            Button("Remove", systemImage: "minus", role: .destructive) {
                count -= 1
                print("removed", count)
            }
        }
        .padding()
    }
}
