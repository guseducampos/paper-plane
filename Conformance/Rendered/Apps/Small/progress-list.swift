import SwiftUI

struct Goal: Identifiable {
    let id: Int
    let title: String
    let done: Int
    let total: Int

    var fraction: Double { Double(done) / Double(total) }
}

struct ContentView: View {
    let goals = [
        Goal(id: 1, title: "Read books", done: 7, total: 12),
        Goal(id: 2, title: "Run km", done: 42, total: 50),
        Goal(id: 3, title: "Learn songs", done: 1, total: 8),
    ]

    var overall: Double {
        goals.map { $0.fraction }.reduce(0, +) / Double(goals.count)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Goals").font(.title3.bold())
                Spacer()
                Gauge(value: overall) {
                    Text("All")
                }
                .gaugeStyle(.accessoryCircularCapacity)
                .frame(width: 44)
            }
            ForEach(goals.sorted { $0.fraction > $1.fraction }) { goal in
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(goal.title)
                        Spacer()
                        Text("\(goal.done)/\(goal.total)")
                            .foregroundStyle(.secondary)
                            .monospacedDigit()
                    }
                    ProgressView(value: goal.fraction)
                        .tint(goal.fraction > 0.8 ? .green : .blue)
                }
            }
        }
        .padding()
        .frame(width: 300)
    }
}
