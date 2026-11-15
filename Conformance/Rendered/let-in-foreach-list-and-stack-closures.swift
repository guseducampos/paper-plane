import SwiftUI

struct Item: Identifiable {
    let id: Int
    let name: String
    let price: Double
}

struct ContentView: View {
    let days = ["Mon", "Tue", "Wed"]
    let selected = "Tue"
    let items = [Item(id: 1, name: "Tea", price: 2.5), Item(id: 2, name: "Cake", price: 4)]

    var body: some View {
        VStack {
            HStack {
                ForEach(days, id: \.self) { day in
                    let isSelected = day == selected
                    Text(day)
                        .fontWeight(isSelected ? .bold : .regular)
                        .foregroundStyle(isSelected ? .white : .primary)
                        .padding(6)
                        .background(isSelected ? Color.blue : Color.clear)
                }
            }
            ForEach(items) { item in
                let total = item.price * 2
                let label = "\(item.name): \(total)"
                Text(label)
            }
            VStack {
                let count = items.count
                Text("\(count) items")
                let first = items[0].name
                Text(first)
            }
            List(items) { item in
                let doubled = item.id * 2
                Text("Row \(doubled)")
            }
            .frame(height: 120)
        }
    }
}
