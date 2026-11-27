import SwiftUI

struct ContentView: View {
    @State private var ticks = 0

    var body: some View {
        Button("Start \(ticks)") {
            Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
                ticks += 1
            }
        }
    }
}
