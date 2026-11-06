import Charts
import SwiftUI

struct ContentView: View {
    var body: some View {
        Chart {
            BarMark(x: .value("Month", "Jan"), y: .value("Amount", 3))
            RuleMark(x: .value("Day", 2))
        }
        .frame(width: 200, height: 120)
    }
}
