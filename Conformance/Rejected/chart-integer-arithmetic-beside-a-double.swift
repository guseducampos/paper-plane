import Charts
import SwiftUI

struct ContentView: View {
    var body: some View {
        Chart {
            BarMark(xStart: .value("S", 1 + 1), xEnd: .value("E", 4.5), y: .value("T", "a"))
        }
    }
}
