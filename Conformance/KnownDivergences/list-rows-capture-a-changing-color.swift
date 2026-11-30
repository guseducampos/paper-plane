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
    let tint: Color
    @State private var seen = false

    var body: some View {
        Text("Row \(number)")
            .foregroundStyle(tint)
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
        let tint: Color = returns.fresh % 2 == 0 ? .primary : .secondary
        VStack(spacing: 0) {
            Text(returns.summary)
                .font(.caption)
            Button("Reset") {
                returns.kept = []
                returns.fresh = 0
            }
            List {
                ForEach(0..<1500, id: \.self) { number in
                    Row(number: number, returns: returns, tint: tint)
                }
            }
            .frame(height: 200)
        }
        .frame(width: 300)
    }
}
