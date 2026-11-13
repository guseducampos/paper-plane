import SwiftUI

struct Item {
    var name: String
    var done: Bool
}

struct ContentView: View {
    @State private var on = false
    @State private var items = [Item(name: "Milk", done: false), Item(name: "Eggs", done: true)]

    var body: some View {
        VStack(alignment: .leading) {
            Button("Flip") {
                on.toggle()
            }
            Button("Check eggs") {
                items[1].done.toggle()
            }
            if on {
                Text("On")
            } else {
                Text("Off")
            }
            ForEach(items, id: \.name) { item in
                if item.done {
                    Text("\(item.name) done")
                } else {
                    Text(item.name)
                }
            }
        }
        .padding()
    }
}
