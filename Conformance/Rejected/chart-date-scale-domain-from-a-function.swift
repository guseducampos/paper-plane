import Charts
import SwiftUI

struct ContentView: View {
    let day = Date(timeIntervalSince1970: 1_700_000_000)

    func span() -> ClosedRange<Date> {
        day...day.addingTimeInterval(86_400)
    }

    var body: some View {
        Chart {
            PointMark(x: .value("Day", day), y: .value("Count", 1))
        }
        .chartXScale(domain: span())
    }
}
