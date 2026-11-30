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

@Observable
final class Marker {
    var value = 0
}

struct Summary: View {
    let returns: Returns

    var body: some View {
        Text(returns.summary)
            .font(.caption)
    }
}

struct Counter: View {
    @State private var count = 0

    var body: some View {
        Button("Count \(count)") { count += 1 }
    }
}

struct Row: View {
    let number: Int
    let returns: Returns
    let marker: Marker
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

    var body: some View {
        let marker = Marker()
        VStack(spacing: 0) {
            Summary(returns: returns)
            Counter()
            List {
                ForEach(0..<5000, id: \.self) { number in
                    Row(number: number, returns: returns, marker: marker)
                }
            }
            .frame(height: 200)
        }
        .frame(width: 300)
    }
}
