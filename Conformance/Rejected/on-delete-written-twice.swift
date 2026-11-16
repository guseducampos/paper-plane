import SwiftUI

struct ContentView: View {
    @State private var items = ["a", "b"]

    var body: some View {
        List {
            ForEach(items, id: \.self) { item in
                Text(item)
            }
            .onDelete { offsets in items.remove(atOffsets: offsets) }
            .onDelete { offsets in print(offsets.count) }
        }
    }
}
