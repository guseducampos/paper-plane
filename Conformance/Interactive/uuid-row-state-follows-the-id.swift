import SwiftUI

struct Item: Identifiable {
    let id = UUID()
    let title: String
}

struct Row: View {
    let title: String
    @State private var taps = 0

    var body: some View {
        Button("\(title) \(taps)") { taps += 1 }
    }
}

struct ContentView: View {
    @State private var items = [Item(title: "A"), Item(title: "B"), Item(title: "C")]
    @State private var selectedID: UUID?

    var body: some View {
        VStack {
            Button("Select last") { selectedID = items.last?.id }
            Button("Swap") { items = [items[2], items[0], items[1]] }
            ForEach(items) { item in
                HStack {
                    Row(title: item.title)
                    if item.id == selectedID {
                        Text("selected")
                    }
                }
            }
            if let selectedID, let index = items.firstIndex(where: { $0.id == selectedID }) {
                Text("selected row \(index)")
            }
        }
        .padding()
    }
}
