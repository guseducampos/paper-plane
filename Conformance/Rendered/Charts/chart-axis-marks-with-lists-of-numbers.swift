import Charts
import SwiftUI

struct ContentView: View {
    let top = 9.5

    var body: some View {
        Chart {
            PointMark(x: .value("Step", 1), y: .value("Amount", 2.5))
            PointMark(x: .value("Step", 6), y: .value("Amount", 9.5))
        }
        .chartXAxis {
            AxisMarks(position: .top, values: [1, 3, 6])
        }
        .chartYAxis {
            AxisMarks(position: .leading, values: [0, 2.5, top]) { _ in
                AxisGridLine()
                AxisTick()
                AxisValueLabel()
            }
        }
    }
}
