import Charts
import SwiftUI

enum Kind: String, Plottable {
    case small
    case large
}

struct ContentView: View {
    let day = Date(timeIntervalSince1970: 1_700_000_000)

    var body: some View {
        Chart {
            PointMark(x: .value("Kind", Kind.small), y: .value("Count", 1))
        }
    }
}
