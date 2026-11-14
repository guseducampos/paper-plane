import SwiftUI
import Charts

struct ContentView: View {
    let items = [1, 2]
    var body: some View {
        Chart {
            let value = 3
            BarMark(x: .value("K", "a"), y: .value("V", value))
        }
    }
}
