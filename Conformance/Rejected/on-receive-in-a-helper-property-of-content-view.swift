import SwiftUI

struct ContentView: View {
    @State private var ticks = 0
    let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var clock: some View {
        Text("\(ticks)")
            .onReceive(timer) { _ in ticks += 1 }
    }

    var body: some View {
        clock
    }
}
