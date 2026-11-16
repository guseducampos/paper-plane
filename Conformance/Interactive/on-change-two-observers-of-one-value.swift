import SwiftUI

struct ContentView: View {
    @State private var count = 0
    @State private var seen = 0

    var body: some View {
        VStack {
            Text("count \(count) seen \(seen)")
            Button("Add") { count += 1 }
        }
        .padding()
        .onChange(of: count) { old, new in
            seen += 1
            print("A", old, new)
        }
        .onChange(of: count) { old, new in
            seen += 1
            print("B", old, new)
        }
    }
}
