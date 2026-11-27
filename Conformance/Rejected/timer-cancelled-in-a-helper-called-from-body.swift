import SwiftUI

func helper(_ work: () -> Void) {
    work()
}

struct ContentView: View {
    let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        helper { timer.upstream.connect().cancel() }
        return Text("Clock").onReceive(timer) { _ in print("tick") }
    }
}
