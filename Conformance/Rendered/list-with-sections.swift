import SwiftUI

struct ContentView: View {
    let fruits = ["Apple", "Banana", "Cherry"]
    let extras = "Extras"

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
            Section(extras) {
                Text("Napkins")
            }
        }
        .frame(width: 320, height: 420)
    }
}
