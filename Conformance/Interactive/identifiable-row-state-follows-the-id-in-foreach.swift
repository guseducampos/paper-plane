import SwiftUI

struct Item: Identifiable {
    let id: Int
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
    @State private var items = [Item(id: 1, title: "A"), Item(id: 2, title: "B")]

    var body: some View {
        VStack {
            Button("Swap") { items = [items[1], items[0]] }
            ForEach(items) { item in Row(title: item.title) }
        }
        .padding()
    }
}
