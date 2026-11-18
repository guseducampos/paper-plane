import Charts
import SwiftUI

struct ContentView: View {
    let domain = 0...10

    var body: some View {
        Chart {
            PointMark(x: .value("X", 1), y: .value("Y", 2))
        }
        .chartXScale(domain: domain)
    }
}
