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

struct Tag: Equatable {
    var label: String
    var number: Int

    static func == (lhs: Tag, rhs: Tag) -> Bool {
        lhs.number == rhs.number
    }
}

struct Row: View {
    let number: Int
    let returns: Returns
    let tag: Tag
    @State private var seen = false

    var body: some View {
        Text("\(tag.label) \(number)")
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
        let tag = Tag(label: "Row", number: returns.fresh)
        VStack(spacing: 0) {
            Text(returns.summary)
                .font(.caption)
            Button("Reset") {
                returns.kept = []
                returns.fresh = 0
            }
            List {
                ForEach(0..<1500, id: \.self) { number in
                    Row(number: number, returns: returns, tag: tag)
                }
            }
            .frame(height: 200)
        }
        .frame(width: 300)
    }
}
