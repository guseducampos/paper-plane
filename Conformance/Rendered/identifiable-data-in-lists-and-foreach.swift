import SwiftUI

struct Fruit: Identifiable {
    let id: Int
    let name: String
    var count: Int
}

struct Tag: Identifiable {
    var id: String
}

struct ContentView: View {
    let fruits = [Fruit(id: 1, name: "Apple", count: 3), Fruit(id: 2, name: "Pear", count: 0), Fruit(id: 3, name: "Plum", count: 7)]
    let tags = [Tag(id: "new"), Tag(id: "sale")]
    let names = ["Ada", "Grace"]

    var body: some View {
        VStack(spacing: 8) {
            List(fruits) { fruit in
                HStack {
                    Text(fruit.name)
                    Spacer()
                    Text("\(fruit.count)")
                }
            }
            .frame(height: 140)
            HStack {
                ForEach(tags) { tag in
                    Text(tag.id)
                        .padding(4)
                        .background(Color.yellow)
                }
            }
            List(names, id: \.self) { name in
                Label(name, systemImage: "person")
            }
            .frame(height: 100)
            ForEach(fruits.filter { $0.count > 0 }) { fruit in
                Text("\(fruit.name) in stock")
            }
        }
        .padding()
        .frame(width: 300)
    }
}
