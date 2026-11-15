import SwiftUI

struct Item {
    var name: String
    var transaction: Bool
}

struct ContentView: View {
    @State private var item = Item(name: "a", transaction: false)

    var body: some View {
        VStack {
            TextField("Name", text: $item.name)
            Toggle("T", isOn: $item.transaction)
        }
    }
}
