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

struct Row: View {
    let number: Int
    let seen: Seen
    @State private var isOn = false

    var body: some View {
        HStack {
            Text("Row \(number)")
            Spacer()
            Toggle("Done", isOn: $isOn)
        }
        .frame(height: 30)
        .onAppear {
                seen.shown.insert(number)
                seen.appeared += 1
            }
        .onDisappear {
                seen.shown.remove(number)
                seen.disappeared += 1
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
                    ForEach(0..<5000, id: \.self) { number in
                        Row(number: number, seen: seen)
                    }
                }
            }
            .frame(height: 200)
        }
        .frame(width: 360)
    }
}
