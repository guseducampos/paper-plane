import SwiftUI

struct ContentView: View {
    @State private var ticks = 0
    let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        let copy = timer
        return Text("\(ticks)")
            .onReceive(copy) { _ in ticks += 1 }
    }
}
