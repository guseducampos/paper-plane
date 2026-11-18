import Charts
import SwiftUI

struct ContentView: View {
    @State private var selected: String?

    var body: some View {
        Chart {
            BarMark(x: .value("Name", "a"), y: .value("Y", 2))
        }
        .chartXSelection(value: $selected)
    }
}
