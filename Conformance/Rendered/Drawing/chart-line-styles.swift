import SwiftUI
import Charts

struct Night: Identifiable {
    let id: Int
    let day: String
    let hours: Double
}

struct ContentView: View {
    let nights = [Night(id: 0, day: "Mon", hours: 6.5), Night(id: 1, day: "Tue", hours: 7.8), Night(id: 2, day: "Wed", hours: 8.2)]

    var body: some View {
        Chart {
            ForEach(nights) { night in
                LineMark(x: .value("Day", night.day), y: .value("Hours", night.hours))
                    .lineStyle(StrokeStyle(lineWidth: 3, lineCap: .round, dash: [5, 3]))
            }
            RuleMark(y: .value("Goal", 7.5))
                .lineStyle(StrokeStyle(lineWidth: 1, dash: [4]))
                .foregroundStyle(.red)
        }
        .frame(width: 300, height: 200)
        .padding()
    }
}
