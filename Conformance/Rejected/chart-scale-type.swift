import Charts
import SwiftUI

struct ContentView: View {
    var body: some View {
        Chart {
            PointMark(x: .value("X", 1), y: .value("Y", 2))
        }
        .chartYScale(type: .log)
    }
}
