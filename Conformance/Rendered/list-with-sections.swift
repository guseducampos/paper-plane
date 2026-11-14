import SwiftUI

struct ContentView: View {
    let fruits = ["Apple", "Banana", "Cherry"]

    var body: some View {
        List {
            Section("Fruits") {
                ForEach(fruits, id: \.self) { fruit in
                    Text(fruit)
                }
            }
            Section {
                Text("Milk")
                Text("Bread")
            } header: {
                Text("Groceries")
            } footer: {
                Text("Two items")
            }
            Section {
                Label("Settings", systemImage: "gear")
            }
        }
        .frame(width: 320, height: 420)
    }
}
