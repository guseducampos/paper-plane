import Charts
import SwiftUI

struct DayChart<Calendar>: View {
    let day: Date
    let tag: Calendar

    var body: some View {
        Chart {
            BarMark(x: .value("Day", day, unit: Calendar.Component.day), y: .value("Count", 1))
        }
    }
}

struct ContentView: View {
    var body: some View {
        DayChart(day: Date(timeIntervalSince1970: 1_700_000_000), tag: 1)
    }
}
