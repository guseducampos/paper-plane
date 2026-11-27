import Charts
import SwiftUI

struct ContentView: View {
    let day = Date(timeIntervalSince1970: 1_700_000_000)

    var body: some View {
        Chart {
            PointMark(x: .value("Day", Decimal(2)), y: .value("Count", 1))
        }
    }
}
