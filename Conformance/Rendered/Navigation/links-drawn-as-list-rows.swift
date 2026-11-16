import SwiftUI

struct Fruit: Identifiable, Hashable {
    let id: Int
    let name: String
}

struct Row: View {
    let fruit: Fruit

    var body: some View {
        NavigationLink(value: fruit) {
            Text(fruit.name)
        }
    }
}

struct ContentView: View {
    let fruits = [Fruit(id: 1, name: "Apple"), Fruit(id: 2, name: "Pear")]

    var body: some View {
        NavigationStack {
            List {
                NavigationLink("Settings") {
                    Text("Settings screen")
                }
                Section("Fruits") {
                    ForEach(fruits) { fruit in
                        Row(fruit: fruit)
                    }
                }
                HStack {
                    NavigationLink("In a stack") { Text("S") }
                    Spacer()
                }
                Text("Plain row")
            }
            .navigationDestination(for: Fruit.self) { fruit in
                Text(fruit.name)
            }
        }
        .frame(width: 320, height: 260)
    }
}
