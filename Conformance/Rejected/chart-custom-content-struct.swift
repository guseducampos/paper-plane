import Charts
import SwiftUI

struct Bars: ChartContent {
    var body: some ChartContent {
        BarMark(x: .value("Name", "a"), y: .value("Count", 1))
    }
}

struct ContentView: View {
    var body: some View {
        Chart {
            Bars()
        }
    }
}
