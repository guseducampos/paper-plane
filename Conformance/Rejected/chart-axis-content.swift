import Charts
import SwiftUI

struct ContentView: View {
    var body: some View {
        Chart {
            BarMark(x: .value("Name", "a"), y: .value("Count", 1))
        }
        .chartXAxis {
            AxisMarks()
        }
    }
}
