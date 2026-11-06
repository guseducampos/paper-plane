import Charts
import SwiftUI

struct ContentView: View {
    let done = true

    var body: some View {
        Chart {
            BarMark(x: .value("Done", done), y: .value("Count", 1))
        }
    }
}
