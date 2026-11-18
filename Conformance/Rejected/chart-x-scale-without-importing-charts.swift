import SwiftUI

struct ContentView: View {
    var body: some View {
        Text("Plot")
            .chartXScale(domain: 0...10)
    }
}
