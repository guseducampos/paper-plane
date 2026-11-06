import SwiftUI

struct Item {
    let title: String
    let price: Double
}

struct Row: View {
    let item: Item

    var body: some View {
        HStack {
            Text(item.title)
            Spacer()
            Text("\(item.price)")
        }
    }
}

struct ContentView: View {
    let selected: Item? = Item(title: "Coffee", price: 3.5)
    let missing: Item? = nil

    var body: some View {
        VStack {
            if let item = selected {
                Row(item: item)
            }
            if let item = missing {
                Row(item: item)
            }
            Text("End")
        }
        .frame(width: 220)
        .padding()
    }
}
