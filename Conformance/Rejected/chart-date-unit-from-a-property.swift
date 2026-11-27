import Charts
import SwiftUI

struct ContentView: View {
    let day = Date(timeIntervalSince1970: 1_700_000_000)
    let unit: Calendar.Component = .day

    var body: some View {
        Chart {
            BarMark(x: .value("Day", day, unit: unit), y: .value("Count", 1))
        }
    }
}
