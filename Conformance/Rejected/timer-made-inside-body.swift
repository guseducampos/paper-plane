import SwiftUI

struct ContentView: View {
    @State private var seconds = 0

    var body: some View {
        Text("\(seconds)")
            .onReceive(Timer.publish(every: 1, on: .main, in: .common).autoconnect()) { _ in seconds += 1 }
    }
}
