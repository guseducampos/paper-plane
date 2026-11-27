import Charts
import SwiftUI

struct Date {
    let day: Int
}

struct ContentView: View {
    let today = Date(day: 3)
    var body: some View {
        Chart {
            PointMark(x: .value("Day", today), y: .value("Count", 1))
        }
    }
}
