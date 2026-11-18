import Charts
import SwiftUI

struct ContentView: View {
    var body: some View {
        Chart {
            BarMark(x: .value("Day", 1), y: .value("Amount", 2))
        }
        .chartOverlay(alignment: .top) { _ in
            Text("Top")
        }
    }
}
