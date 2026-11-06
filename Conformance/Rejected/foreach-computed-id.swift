import SwiftUI

struct Item {
    let name: String
    var id: String { name }
}

let items = [Item(name: "Tea")]

struct ContentView: View {
    var body: some View {
        VStack {
            ForEach(items, id: \.id) { item in
                Text(item.name)
            }
        }
    }
}
