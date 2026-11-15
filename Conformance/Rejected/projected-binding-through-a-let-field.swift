import SwiftUI

struct Item {
    let title: String
}

struct ContentView: View {
    @State private var item = Item(title: "a")

    var body: some View {
        TextField("Title", text: $item.title)
    }
}
