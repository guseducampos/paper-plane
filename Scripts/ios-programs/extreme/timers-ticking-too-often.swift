import SwiftUI

struct ContentView: View {
    @State private var ticks = 0
    let a = Timer.publish(every: 0.01, on: .main, in: .common).autoconnect()
    let b = Timer.publish(every: 0.01, on: .main, in: .common).autoconnect()
    let c = Timer.publish(every: 0.01, on: .main, in: .common).autoconnect()
    let d = Timer.publish(every: 0.01, on: .main, in: .common).autoconnect()
    let e = Timer.publish(every: 0.01, on: .main, in: .common).autoconnect()
    let f = Timer.publish(every: 0.01, on: .main, in: .common).autoconnect()

    var body: some View {
        Text("Ticks \(ticks)")
            .onReceive(a) { _ in ticks += 1 }
            .onReceive(b) { _ in ticks += 1 }
            .onReceive(c) { _ in ticks += 1 }
            .onReceive(d) { _ in ticks += 1 }
            .onReceive(e) { _ in ticks += 1 }
            .onReceive(f) { _ in ticks += 1 }
    }
}
