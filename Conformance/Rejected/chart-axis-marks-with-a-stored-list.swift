import Charts
import SwiftUI

struct ContentView: View {
    let days = [1, 2]

    var body: some View {
        Chart {
            BarMark(x: .value("Day", 1), y: .value("Amount", 2))
        }
        .chartXAxis {
            AxisMarks(values: days)
        }
    }
}
