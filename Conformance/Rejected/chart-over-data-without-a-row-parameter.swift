import Charts
import SwiftUI

struct ContentView: View {
    let values = [1, 2, 3]

    var body: some View {
        Chart(values, id: \.self) { BarMark(x: .value("A", "a"), y: .value("B", 1)) }
    }
}
