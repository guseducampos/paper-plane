import SwiftUI

struct ContentView: View {
    @State private var items = ["a", "b"]

    var body: some View {
        List {
            Text("a")
        }
        .onDelete { offsets in
            items.remove(atOffsets: offsets)
        }
    }
}
