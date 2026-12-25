import Charts
import SwiftUI

struct ContentView: View {
    let start = Date(timeIntervalSinceReferenceDate: 0)

    var body: some View {
        Chart {
            LineMark(x: .value("Day", start), y: .value("Amount", 2))
            LineMark(x: .value("Day", start.addingTimeInterval(864_000)), y: .value("Amount", 5))
        }
        .chartXAxis {
            AxisMarks(values: [start, start.addingTimeInterval(432_000)]) { _ in
                AxisGridLine()
                AxisValueLabel(format: .dateTime.month(.abbreviated).day())
            }
        }
    }
}
