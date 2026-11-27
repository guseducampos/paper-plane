import Charts
import SwiftUI

struct ContentView: View {
    @State private var selected: Date?
    let day = Date(timeIntervalSince1970: 1_700_000_000)

    var body: some View {
        Chart {
            PointMark(x: .value("Day", day), y: .value("Count", 1))
        }
        .chartXSelection(value: $selected)
    }
}
