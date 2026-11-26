import SwiftUI
import Charts

struct ContentView: View {
    var body: some View {
        Chart {
            var taps = 0
            BarMark(x: .value("Name", "a"), y: .value("Count", 1))
                .annotation {
                    Button("Tap") {
                        taps += 1
                        print(taps)
                    }
                }
        }
    }
}
