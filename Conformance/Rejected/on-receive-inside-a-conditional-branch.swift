import SwiftUI

struct ContentView: View {
    @State private var running = true
    @State private var ticks = 0
    let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        VStack {
            Toggle("Running", isOn: $running)
            if running {
                Text("\(ticks)")
                    .onReceive(timer) { _ in ticks += 1 }
            }
        }
    }
}
