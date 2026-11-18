import SwiftUI

struct Card<Item, Content: View>: View {
    let title: String
    let items: [Item]
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack {
            Text("\(title) of \(items.count)").font(.headline)
            content()
        }
        .padding(6)
        .border(Color.gray)
    }
}

struct Counter: View {
    let name: String
    @State private var count = 0

    var body: some View {
        Button("\(name) \(count)") {
            count += 1
            print(name, count)
        }
    }
}

struct ContentView: View {
    @State private var renames = 0

    var body: some View {
        VStack {
            Button("Rename \(renames)") { renames += 1 }
            Card(title: "Card \(renames)", items: Array(0..<renames)) {
                Counter(name: "A")
                Counter(name: "B")
            }
        }
        .frame(width: 220, height: 160)
    }
}
