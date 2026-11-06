import Charts
import SwiftUI

struct ContentView: View {
    var body: some View {
        Chart {
            PointMark(x: .value("Day", Date()), y: .value("Count", 1))
        }
    }
}
