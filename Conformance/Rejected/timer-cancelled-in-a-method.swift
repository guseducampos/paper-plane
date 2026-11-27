import SwiftUI

struct ContentView: View {
    @State private var ticks = 0
    let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    func stop() {
        timer.upstream.connect().cancel()
    }

    var body: some View {
        VStack {
            Text("\(ticks)")
            Button("Stop") { stop() }
        }
        .onReceive(timer) { _ in ticks += 1 }
    }
}
