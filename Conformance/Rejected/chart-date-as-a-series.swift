import Charts
import SwiftUI

struct ContentView: View {
    let day = Date(timeIntervalSince1970: 1_700_000_000)

    var body: some View {
        Chart {
            LineMark(x: .value("Count", 1), y: .value("Total", 2), series: .value("Day", day))
        }
    }
}
