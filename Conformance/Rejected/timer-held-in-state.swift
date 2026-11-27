import SwiftUI

struct ContentView: View {
    @State private var seconds = 0
    @State private var timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        Text("\(seconds)")
            .onReceive(timer) { _ in seconds += 1 }
    }
}
