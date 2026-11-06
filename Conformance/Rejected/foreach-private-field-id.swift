import SwiftUI

struct Item {
    private let key = 1
    let name: String
}

let items = [Item(name: "Tea")]

struct ContentView: View {
    var body: some View {
        VStack {
            ForEach(items, id: \.key) { item in
                Text(item.name)
            }
        }
    }
}
