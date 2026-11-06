import Charts
import SwiftUI

struct ContentView: View {
    var body: some View {
        Chart {
            BarMark(x: .value("Span", 1..<3), y: .value("Count", 1))
        }
    }
}
