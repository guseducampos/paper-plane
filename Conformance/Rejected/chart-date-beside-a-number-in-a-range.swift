import Charts
import SwiftUI

struct ContentView: View {
    let day = Date(timeIntervalSince1970: 1_700_000_000)

    var body: some View {
        Chart {
            BarMark(xStart: .value("Start", day), xEnd: .value("End", 3), y: .value("Task", "Build"))
        }
    }
}
