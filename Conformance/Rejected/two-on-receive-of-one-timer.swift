import SwiftUI

struct ContentView: View {
    @State private var ticks = 0
    @State private var log = ""
    let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        Text("\(ticks) \(log)")
            .onReceive(timer) { _ in ticks += 1 }
            .onReceive(timer) { _ in log += "." }
    }
}
