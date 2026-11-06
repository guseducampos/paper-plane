import Charts
import SwiftUI

struct ContentView: View {
    var body: some View {
        Chart {
            BarMark(x: .value(Text("Name"), "a"), y: .value("Count", 1))
        }
    }
}
