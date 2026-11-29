import SwiftUI

@Observable
final class Seen {
    var shown: Set<Int> = []
    var appeared = 0
    var disappeared = 0
    var tasks = 0

    var summary: String {
        let sorted = shown.sorted()
        return "shown \(sorted.first ?? -1) to \(sorted.last ?? -1), \(appeared) appeared, \(disappeared) disappeared, \(tasks) tasks"
    }
}

func weight(_ n: Int) -> Int {
    var total = 0
    for k in 0..<20_000 { total = (total + k * (n + 1)) % 1_000_003 }
    return total
}

struct Row: View {
    let number: Int
    let seen: Seen

    var body: some View {
        Text("Row \(number): \(weight(number))")
            .frame(height: 30)
            .onAppear {
                seen.shown.insert(number)
                seen.appeared += 1
            }
            .onDisappear {
                seen.shown.remove(number)
                seen.disappeared += 1
            }
            .task {
                seen.tasks += 1
            }
    }
}

struct ContentView: View {
    @State private var seen = Seen()

    var body: some View {
        VStack(spacing: 0) {
            Text(seen.summary)
                .font(.caption)
            ScrollView {
                LazyVStack(spacing: 0) {
                    ForEach(0..<300, id: \.self) { number in
                        Row(number: number, seen: seen)
                    }
                }
            }
            .frame(height: 200)
        }
        .frame(width: 360)
    }
}
