import Charts
import SwiftUI

struct ContentView: View {
    let unit = "kg"

    var body: some View {
        Chart {
            BarMark(x: .value("Weight \(unit)", 3), y: .value("Item", "a"))
        }
    }
}
