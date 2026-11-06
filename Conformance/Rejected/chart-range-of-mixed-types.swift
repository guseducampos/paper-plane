import Charts
import SwiftUI

struct ContentView: View {
    let start = 1

    var body: some View {
        Chart {
            BarMark(xStart: .value("Start", start), xEnd: .value("End", 2.5), y: .value("Task", "a"))
        }
    }
}
