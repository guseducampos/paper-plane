import SwiftUI

struct ContentView: View {
    @State private var items = ["Milk", "Eggs"]

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 8) {
                ForEach(items, id: \.self) { item in
                    Text(item)
                }
            }
            .padding()
            .navigationTitle("Groceries")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button("Add") { items.append("Bread") }
                }
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { }
                }
                ToolbarItemGroup(placement: .automatic) {
                    Button("One") { }
                    Button("Two") { }
                }
                ToolbarItem(placement: .principal) {
                    Text("Center")
                }
            }
        }
    }
}
