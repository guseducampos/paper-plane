import Charts
import SwiftUI

struct ContentView: View {
    let day = Date(timeIntervalSince1970: 1_700_000_000)

    func chart<Calendar: View>(_ label: Calendar) -> some View {
        Chart {
            BarMark(x: .value("Day", day, unit: Calendar.Component.day), y: .value("Count", 1))
        }
    }

    var body: some View {
        chart(Text("a"))
    }
}
