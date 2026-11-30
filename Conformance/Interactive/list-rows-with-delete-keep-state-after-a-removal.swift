import SwiftUI

@Observable
final class Returns {
    var kept: Set<Int> = []
    var fresh = 0

    var summary: String {
        let sorted = kept.sorted()
        return "kept \(sorted.first ?? -1) to \(sorted.last ?? -1), \(kept.count) rows, \(fresh) fresh"
    }
}

struct Item: Identifiable {
    let id: Int
}

struct Row: View {
    let number: Int
    let returns: Returns
    @State private var seen = false

    var body: some View {
        Text("Row \(number)")
            .frame(maxWidth: .infinity, alignment: .leading)
            .frame(height: 30)
            .onAppear {
                if seen {
                    returns.kept.insert(number)
                } else {
                    returns.fresh += 1
                }
                seen = true
            }
    }
}

struct ContentView: View {
    @State private var returns = Returns()
    @State private var items = (0..<1500).map { Item(id: $0) }

    var body: some View {
        VStack(spacing: 0) {
            Text(returns.summary)
                .font(.caption)
            HStack {
                Button("Reset") {
                    returns.kept = []
                    returns.fresh = 0
                }
                Button("Delete second") {
                    delete(at: IndexSet(integer: 1))
                }
            }
            List {
                ForEach(items) { item in
                    Row(number: item.id, returns: returns)
                }
                .onDelete(perform: delete)
            }
            .frame(height: 200)
        }
        .frame(width: 300)
    }

    func delete(at offsets: IndexSet) {
        items.remove(atOffsets: offsets)
    }
}
