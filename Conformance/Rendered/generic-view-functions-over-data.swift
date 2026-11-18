import SwiftUI

struct Fruit: Identifiable {
    let id: Int
    let name: String
}

struct ContentView: View {
    let fruits = [Fruit(id: 1, name: "Apple"), Fruit(id: 2, name: "Pear")]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            list(fruits) { fruit in
                Text(fruit.name)
            }
            list([10, 20, 30].map { Fruit(id: $0, name: "Box \($0)") }) { fruit in
                Label(fruit.name, systemImage: "shippingbox")
            }
            tagged("Count", value: 3) { value in
                Text("\(value)").bold()
            }
            tagged("Name", value: "Fig") { value in
                Text(value).italic()
            }
        }
        .frame(width: 240)
    }

    func list<Item: Identifiable, Row: View>(_ items: [Item], @ViewBuilder row: @escaping (Item) -> Row) -> some View {
        VStack(alignment: .leading) {
            ForEach(items) { item in
                row(item)
            }
        }
        .padding(4)
        .border(Color.gray)
    }

    func tagged<Value, Content: View>(_ title: String, value: Value, @ViewBuilder content: (Value) -> Content) -> some View {
        HStack {
            Text(title)
            content(value)
        }
    }
}
