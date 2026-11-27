import SwiftUI

struct ContentView: View {
    let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        func task(_ work: () -> Void) { work() }
        task { timer.upstream.connect().cancel() }
        return Text("Clock").onReceive(timer) { _ in print("tick") }
    }
}
