import Charts
import SwiftUI

struct ContentView: View {
    let day = Date(timeIntervalSince1970: 1_700_000_000)

    var body: some View {
        Chart {
            BarMark(x: .value("Span", day..<day.addingTimeInterval(3_600)), y: .value("Count", 1))
        }
    }
}
