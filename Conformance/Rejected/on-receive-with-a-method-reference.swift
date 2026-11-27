import SwiftUI

struct ContentView: View {
    @State private var ticks = 0
    let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    func tick(_ date: Date) {
        ticks += 1
    }

    var body: some View {
        Text("\(ticks)")
            .onReceive(timer, perform: tick)
    }
}
