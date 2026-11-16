import SwiftUI

struct ContentView: View {
    @State private var count = 0
    @State private var name = ""

    var body: some View {
        VStack(spacing: 12) {
            Text("Count \(count)")
            Button("Add") {
                count += 1
                print("count", count)
            }
            TextField("Name", text: $name)
            Text("Hello \(name)")
        }
        .padding()
    }
}
