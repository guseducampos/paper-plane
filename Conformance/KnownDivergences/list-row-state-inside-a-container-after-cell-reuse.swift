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

struct Inner: View {
    let number: Int
    let returns: Returns
    @State private var seen = false

    var body: some View {
        Text("Row \(number)")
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

struct Row: View {
    let number: Int
    let returns: Returns

    var body: some View {
        HStack {
            Inner(number: number, returns: returns)
            Spacer()
        }
        .frame(height: 30)
    }
}

struct ContentView: View {
    @State private var returns = Returns()

    var body: some View {
        VStack(spacing: 0) {
            Text(returns.summary)
                .font(.caption)
            List {
                ForEach(0..<2000, id: \.self) { number in
                    Row(number: number, returns: returns)
                }
            }
            .frame(height: 200)
        }
        .frame(width: 300)
    }
}
