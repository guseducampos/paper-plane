import SwiftUI

struct ContentView: View {
    @State private var ticks = 0
    let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        let task: (() -> Void) -> Void = { work in work() }
        task { timer.upstream.connect().cancel() }
        return Text("\(ticks)")
            .onReceive(timer) { _ in ticks += 1; print(ticks) }
    }
}
