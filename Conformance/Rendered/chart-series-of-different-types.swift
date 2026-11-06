import Charts
import SwiftUI

struct ContentView: View {
    var body: some View {
        Chart {
            PointMark(x: .value("A", 1), y: .value("B", 2))
                .foregroundStyle(by: .value("k", 1))
            PointMark(x: .value("A", 2), y: .value("B", 3))
                .foregroundStyle(by: .value("k", "a"))
        }
        .frame(width: 200, height: 120)
    }
}
