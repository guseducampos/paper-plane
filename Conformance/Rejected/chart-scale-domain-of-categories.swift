import Charts
import SwiftUI

struct ContentView: View {
    var body: some View {
        Chart {
            BarMark(x: .value("Name", "a"), y: .value("Y", 2))
        }
        .chartXScale(domain: ["a", "b"])
    }
}
