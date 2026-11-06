import Charts
import SwiftUI

struct ContentView: View {
    var body: some View {
        Chart {
            BarMark(x: .value("A", "a"), y: .value("B", 1))
                .padding()
        }
    }
}
