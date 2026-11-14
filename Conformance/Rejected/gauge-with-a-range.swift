import SwiftUI

struct ContentView: View {
    var body: some View {
        Gauge(value: 5, in: 0...10) {
            Text("g")
        }
    }
}
