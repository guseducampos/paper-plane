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

struct ContentView: View {
    @State private var returns = Returns()
    @State private var target = 0
    @State private var jumps = 0

    var body: some View {
        VStack(spacing: 0) {
            Text(returns.summary)
                .font(.caption)
            HStack {
                Button("Down") {
                    target = 300
                    jumps += 1
                }
                Button("Middle") {
                    target = 40
                    jumps += 1
                }
                Button("Up") {
                    target = 0
                    jumps += 1
                }
            }
            ScrollViewReader { proxy in
                Form { Section {
                    ForEach(0..<5000, id: \.self) { number in
                        Row(number: number, returns: returns)
                    }
                } }
                .onChange(of: jumps) {
                    proxy.scrollTo(target, anchor: .top)
                }
            }
        }
    }
}
