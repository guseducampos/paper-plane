import SwiftUI

struct ContentView: View {
    @State private var ticks = 0
    let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        VStack {
            Text("\(ticks)")
            Button(action: {}) {
                let _ = timer.upstream.connect().cancel()
                Text("Stop")
            }
        }
        .onReceive(timer) { _ in ticks += 1; print(ticks) }
    }
}
