import SwiftUI

struct Item {
    let name: String
    let price: Int
}

let items = [Item(name: "Tea", price: 3), Item(name: "Cake", price: 5)]

struct ContentView: View {
    var body: some View {
        VStack {
            ForEach(items, id: \.name) { item in
                HStack {
                    Text(item.name)
                    Text("\(item.price)")
                }
            }
        }
    }
}
