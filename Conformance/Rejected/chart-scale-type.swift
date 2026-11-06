import Charts
import SwiftUI

struct ContentView: View {
    var body: some View {
        Chart {
            PointMark(x: .value("A", 1), y: .value("B", 2))
        }
        .chartXScale(type: .log)
    }
}
