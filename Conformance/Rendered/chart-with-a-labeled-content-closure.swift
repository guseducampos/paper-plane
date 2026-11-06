import Charts
import SwiftUI

struct ContentView: View {
    var body: some View {
        Chart(content: {
            BarMark(x: .value("Name", "a"), y: .value("Count", 2))
            BarMark(x: .value("Name", "b"), y: .value("Count", 5))
        })
        .frame(width: 200, height: 120)
    }
}
