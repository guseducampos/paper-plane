import SwiftUI

struct ContentView: View {
    let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    init() {
        func task(_ work: () -> Void) { work() }
        task { timer.upstream.connect().cancel() }
    }

    var body: some View {
        Text("Clock").onReceive(timer) { _ in print("tick") }
    }
}
