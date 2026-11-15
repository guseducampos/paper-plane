import SwiftUI

struct Item: Identifiable {
    var id: Int
    var title: String
}

struct ContentView: View {
    @State private var items = [Item(id: 1, title: "a")]

    var body: some View {
        VStack {
            ForEach($items) { item in
                Text(item.title)
            }
        }
    }
}
