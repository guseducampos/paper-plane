import Charts
import SwiftUI

protocol Calendar {
    func name() -> String
}

struct ContentView: View {
    let day = Date(timeIntervalSince1970: 1_700_000_000)

    var body: some View {
        Chart {
            BarMark(x: .value("Day", day, unit: Calendar.Component.day), y: .value("Count", 1))
        }
    }
}
