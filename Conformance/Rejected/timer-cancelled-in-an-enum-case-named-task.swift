import SwiftUI

enum Job {
    case task(() -> Void)
}

struct ContentView: View {
    @State private var ticks = 0
    let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        if case .task(let work) = Job.task({ timer.upstream.connect().cancel() }) { work() }
        return Text("\(ticks)")
            .onReceive(timer) { _ in ticks += 1; print(ticks) }
    }
}
