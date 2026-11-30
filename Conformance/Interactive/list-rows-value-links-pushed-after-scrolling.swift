import SwiftUI

@Observable
final class Visits {
    var kept: Set<Int> = []
    var fresh = 0

    var summary: String {
        let sorted = kept.sorted()
        return "kept \(sorted.first ?? -1) to \(sorted.last ?? -1), \(kept.count) rows, \(fresh) fresh"
    }
}

struct LinkRow: View {
    let number: Int
    let visits: Visits
    @State private var seen = false

    var body: some View {
        NavigationLink(value: number) {
            Text("Row \(number)")
        }
        .onAppear {
            if seen {
                visits.kept.insert(number)
            } else {
                visits.fresh += 1
            }
            seen = true
        }
    }
}

struct Detail: View {
    let number: Int

    var body: some View {
        Text("Detail \(number)")
            .onAppear { print("showing \(number)") }
    }
}

struct ContentView: View {
    @State private var visits = Visits()
    @State private var jumps = 0
    @State private var path: [Int] = []

    var body: some View {
        VStack(spacing: 0) {
            Text(visits.summary)
                .font(.caption)
            HStack {
                Button("Far") { jumps += 1 }
                Button("Back") {
                    if !path.isEmpty {
                        path.removeLast()
                    }
                }
            }
            NavigationStack(path: $path) {
                ScrollViewReader { proxy in
                    List(0..<5000, id: \.self) { number in
                        LinkRow(number: number, visits: visits)
                    }
                    .onChange(of: jumps) {
                        proxy.scrollTo(4200, anchor: .top)
                    }
                }
                .navigationDestination(for: Int.self) { number in
                    Detail(number: number)
                }
            }
            .frame(height: 240)
        }
        .frame(width: 320)
    }
}
