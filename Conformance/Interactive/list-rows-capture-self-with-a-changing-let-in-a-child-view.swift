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

struct Row: View {
    let number: Int
    let returns: Returns
    let title: String
    @State private var seen = false

    var body: some View {
        Text("\(title) \(number)")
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

struct RowList: View {
    let returns: Returns
    let tick: Int
    let title = "Row"

    var body: some View {
        List {
            ForEach(0..<1500, id: \.self) { number in
                Row(number: number, returns: returns, title: title)
            }
        }
    }
}

struct ContentView: View {
    @State private var returns = Returns()

    var body: some View {
        VStack(spacing: 0) {
            Text(returns.summary)
                .font(.caption)
            Button("Reset") {
                returns.kept = []
                returns.fresh = 0
            }
            RowList(returns: returns, tick: returns.fresh)
                .frame(height: 200)
        }
        .frame(width: 300)
    }
}
