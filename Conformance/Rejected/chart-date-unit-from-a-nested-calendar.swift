import Charts
import SwiftUI

struct ContentView: View {
    enum Calendar {
        enum Component { case day }
    }
    let day = Date(timeIntervalSince1970: 1_700_000_000)

    var body: some View {
        Chart {
            BarMark(x: .value("Day", day, unit: Calendar.Component.day), y: .value("Count", 1))
        }
    }
}
