import SwiftUI

struct ContentView: View {
    @State private var showsFavorites = false
    @State private var level = 2
    @State private var expanded = false
    let items = ["Apple", "Banana", "Cherry", "Date"]

    var body: some View {
        VStack(spacing: 12) {
            Toggle("Favorites only", isOn: $showsFavorites.animation())
            Stepper("Level \(level)", value: $level.animation(.easeInOut), in: 0...5)
            Toggle("Expanded", isOn: $expanded.animation(nil))
            ForEach(showsFavorites ? Array(items.prefix(2)) : items, id: \.self) { item in
                Text(item)
            }
            if expanded {
                Text("Details")
            }
            Text("Level is \(level)")
        }
        .padding()
    }
}
