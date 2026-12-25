import Charts
import SwiftUI

struct ContentView: View {
    var body: some View {
        Chart {
            BarMark(x: .value("Day", 1), y: .value("Amount", 2))
        }
        .chartXAxis {
            AxisMarks(values: [0, 2_000_000_000])
        }
    }
}
