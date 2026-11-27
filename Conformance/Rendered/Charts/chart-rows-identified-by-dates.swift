import Charts
import SwiftUI

struct Day {
    let date: Date
    let count: Int
}

struct Stamp: Identifiable {
    let date: Date
    let count: Int
    var id: Date { date }
}

struct ContentView: View {
    let start = Date(timeIntervalSince1970: 1_700_000_000)
    var days: [Day] { (0..<5).map { Day(date: start.addingTimeInterval(Double($0) * 86_400), count: $0 * 2) } }
    var stamps: [Stamp] { (0..<5).map { Stamp(date: start.addingTimeInterval(Double($0) * 86_400), count: $0 + 1) } }

    var body: some View {
        VStack {
            Chart {
                ForEach(days, id: \.date) { day in
                    BarMark(x: .value("Day", day.date, unit: .day), y: .value("Count", day.count))
                }
            }
            Chart(days, id: \.date) { day in
                LineMark(x: .value("Day", day.date), y: .value("Count", day.count))
            }
            Chart(stamps) { stamp in
                PointMark(x: .value("Day", stamp.date), y: .value("Count", stamp.count))
            }
        }
        .padding()
        .frame(width: 320, height: 360)
    }
}
