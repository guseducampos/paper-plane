import Charts
import SwiftUI

struct ContentView: View {
    let day = Date(timeIntervalSince1970: 1_700_000_000)

    var body: some View {
        Chart {
            BarMark(x: .value("Day", day, unit: .day), y: .value("Count", 1))
        }
        .chartXAxis {
            AxisMarks(values: .stride(by: .day))
        }
    }
}
