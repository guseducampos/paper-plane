import SwiftUI

@Observable
final class Seen {
    var shown: Set<Int> = []
    var appeared = 0
    var disappeared = 0

    var summary: String {
        let sorted = shown.sorted()
        return "shown \(sorted.first ?? -1) to \(sorted.last ?? -1), \(shown.count) rows, \(appeared) appeared, \(disappeared) disappeared"
    }
}

struct Item: Identifiable {
    let id: Int
    let title: String
}

struct ItemRow: View {
    let item: Item
    let seen: Seen
    @State private var taps = 0

    var body: some View {
        HStack {
            Text("\(item.title) taps \(taps)")
            Spacer()
        }
        .frame(height: 30)
        .onAppear {
                seen.shown.insert(item.id)
                seen.appeared += 1
            }
        .onDisappear {
                seen.shown.remove(item.id)
                seen.disappeared += 1
            }
    }
}

struct ContentView: View {
    @State private var items = (0..<3000).map { Item(id: $0, title: "Item \($0)") }
    @State private var nextID = 10_000
    @State private var seen = Seen()

    var body: some View {
        VStack(spacing: 0) {
            Text(seen.summary)
                .font(.caption)
            HStack {
                Button("Insert") {
                    items.insert(Item(id: nextID, title: "New \(nextID)"), at: 22)
                    nextID += 1
                }
                Button("Remove") { items.remove(at: 21) }
                Button("Move") { items.insert(items.removeLast(), at: 23) }
                Button("Shuffle titles") {
                    items = items.map { Item(id: $0.id, title: $0.title + "!") }
                }
            }
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(items) { item in
                        ItemRow(item: item, seen: seen)
                    }
                }
            }
            .frame(height: 200)
        }
        .frame(width: 360)
    }
}
