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
    let label: String
    @State private var seen = false

    var body: some View {
        Text("\(label) \(number)")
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

    var body: some View {
        let label = String(repeating: "Row", count: 4 + returns.fresh * 0)
        VStack(spacing: 0) {
            Text(returns.summary)
                .font(.caption)
            Button("Reset") {
                returns.kept = []
                returns.fresh = 0
            }
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(0..<5000, id: \.self) { number in
                        Row(number: number, returns: returns, label: label)
                    }
                }
            }
            .frame(height: 200)
        }
        .frame(width: 300)
    }
}
