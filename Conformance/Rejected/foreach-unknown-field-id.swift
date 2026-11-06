import SwiftUI

struct Item {
    let name: String
}

let items = [Item(name: "Tea")]

struct ContentView: View {
    var body: some View {
        VStack {
            ForEach(items, id: \.missing) { item in
                Text(item.name)
            }
        }
    }
}
