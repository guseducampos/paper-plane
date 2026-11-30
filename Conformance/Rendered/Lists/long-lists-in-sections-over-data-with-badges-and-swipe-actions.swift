import SwiftUI

struct Fruit: Identifiable {
    let id: Int
    let name: String
}

struct ContentView: View {
    private let fruits = (0..<10_000).map { Fruit(id: $0, name: "Fruit \($0)") }
    private let names = (0..<10_000).map { "Name \($0)" }

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            List {
                Text("Before the rows")
                Section {
                    ForEach(0..<10_000, id: \.self) { number in
                        Text("Row \(number)")
                            .badge(number.isMultiple(of: 3) ? number : 0)
                    }
                } header: {
                    Text("Numbers")
                } footer: {
                    Text("Footer")
                }
                ForEach(names, id: \.self) { name in
                    Text(name)
                        .swipeActions {
                            Button("Flag") {}
                        }
                }
                Text("After the rows")
            }
            .frame(width: 220, height: 300)
            List(fruits) { fruit in
                Text(fruit.name)
            }
            .frame(width: 160, height: 300)
            List(names, id: \.self) { name in
                Label(name, systemImage: "star")
            }
            .frame(width: 160, height: 300)
        }
    }
}
