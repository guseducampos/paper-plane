import Charts
import SwiftUI

struct ContentView: View {
    @State private var selected: ClosedRange<Int>?

    var body: some View {
        Chart {
            PointMark(x: .value("X", 1), y: .value("Y", 2))
        }
        .chartXSelection(range: $selected)
    }
}
