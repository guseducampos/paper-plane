import SwiftUI

struct Clock: View {
    let timer: Publishers.Autoconnect<Timer.TimerPublisher>
    @State private var ticks = 0

    var body: some View {
        Text("\(ticks)")
            .onReceive(timer) { _ in ticks += 1 }
    }
}

struct ContentView: View {
    let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        Clock(timer: timer)
    }
}
