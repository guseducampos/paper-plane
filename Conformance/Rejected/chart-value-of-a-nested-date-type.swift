import Charts
import SwiftUI

struct ContentView: View {
    struct Date {
        let day: Int
    }

    var body: some View {
        Chart {
            PointMark(x: .value("Day", Date(day: 2)), y: .value("Count", 1))
        }
    }
}
