import SwiftUI

struct Item: Identifiable {
    var id: String
}

struct ContentView: View {
    @State private var item = Item(id: "a")

    var body: some View {
        TextField("ID", text: $item.id)
    }
}
