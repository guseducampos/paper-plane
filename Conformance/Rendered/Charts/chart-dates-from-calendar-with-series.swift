import Charts
import SwiftUI

struct Step {
    let city: String
    let day: Date
    let count: Int
}

struct ContentView: View {
    let first = Date(timeIntervalSince1970: 1_700_000_000)

    var steps: [Step] {
        let calendar = Calendar.current
        let start = calendar.startOfDay(for: first)
        var result: [Step] = []
        for offset in 0..<7 {
            if let day = calendar.date(byAdding: .day, value: offset, to: start) {
                result.append(Step(city: "Lima", day: day, count: 4_000 + offset * 900))
                result.append(Step(city: "Oslo", day: day.addingTimeInterval(3_600), count: 9_000 - offset * 700))
            }
        }
        return result
    }

    var body: some View {
        VStack {
            Chart {
                ForEach(steps.indices, id: \.self) { index in
                    LineMark(x: .value("Day", steps[index].day), y: .value("Steps", steps[index].count))
                        .foregroundStyle(by: .value("City", steps[index].city))
                        .symbol(by: .value("City", steps[index].city))
                        .interpolationMethod(.catmullRom)
                }
            }
            .frame(height: 150)
            Chart {
                ForEach(steps.indices, id: \.self) { index in
                    BarMark(x: .value("Day", steps[index].day, unit: .day), y: .value("Steps", steps[index].count))
                        .foregroundStyle(by: .value("City", steps[index].city))
                }
            }
            .chartLegend(position: .top)
            .frame(height: 150)
        }
        .padding()
        .frame(width: 320)
    }
}
