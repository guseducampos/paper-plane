import SwiftUI
import Charts

struct Night: Identifiable {
    let id = UUID()
    let day: String
    let hours: Double
    let quality: Int
}

struct ContentView: View {
    @State private var nights = [
        Night(day: "Mon", hours: 7.2, quality: 4),
        Night(day: "Tue", hours: 6.1, quality: 3),
        Night(day: "Wed", hours: 8.0, quality: 5),
        Night(day: "Thu", hours: 5.5, quality: 2),
        Night(day: "Fri", hours: 7.8, quality: 4)
    ]
    @State private var goal = 8.0

    var average: Double {
        nights.map(\.hours).reduce(0, +) / Double(nights.count)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Sleep").font(.largeTitle).bold()
            Text("Average \(average, specifier: "%.1f") h")
            Chart {
                ForEach(nights) { night in
                    BarMark(
                        x: .value("Day", night.day),
                        y: .value("Hours", night.hours)
                    )
                    .foregroundStyle(night.hours >= goal ? Color.green : Color.indigo)
                    .annotation(position: .top) {
                        Text(String(format: "%.1f", night.hours)).font(.caption2)
                    }
                }
                RuleMark(y: .value("Goal", goal))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [4]))
                    .foregroundStyle(.red)
            }
            .frame(height: 220)
            Stepper("Goal: \(goal, specifier: "%.1f") h", value: $goal, in: 5...10, step: 0.5)
            ForEach(nights) { night in
                HStack {
                    Text(night.day)
                    Spacer()
                    ForEach(0..<5) { i in
                        Image(systemName: i < night.quality ? "star.fill" : "star")
                            .foregroundStyle(.yellow)
                    }
                }
            }
        }
        .padding()
    }
}
