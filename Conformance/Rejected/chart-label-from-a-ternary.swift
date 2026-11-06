import Charts
import SwiftUI

struct ContentView: View {
    let isWeekly = true

    var body: some View {
        Chart {
            BarMark(x: .value(isWeekly ? "Week" : "Month", "a"), y: .value("Count", 1))
        }
    }
}
