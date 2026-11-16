import SwiftUI

struct ContentView: View {
    @State private var items = ["a", "b"]

    var body: some View {
        List {
            ForEach(items, id: \.self) { item in
                Text(item)
            }
        }
        .refreshable {
            items.append("c")
        }
    }
}
