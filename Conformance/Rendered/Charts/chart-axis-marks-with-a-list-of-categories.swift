import Charts
import SwiftUI

struct ContentView: View {
    var body: some View {
        Chart {
            BarMark(x: .value("Year", "2001"), y: .value("Amount", 2))
            BarMark(x: .value("Year", "2002"), y: .value("Amount", 3))
            BarMark(x: .value("Year", "2003"), y: .value("Amount", 5))
            BarMark(x: .value("Year", "2004"), y: .value("Amount", 4))
        }
        .chartXAxis {
            AxisMarks(values: ["2001", "2004"]) { _ in
                AxisValueLabel()
            }
        }
    }
}
