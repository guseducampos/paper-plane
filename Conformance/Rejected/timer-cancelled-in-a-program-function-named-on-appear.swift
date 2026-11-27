import SwiftUI

enum Runner {
    static func onAppear(_ work: () -> Void) { work() }
}

struct ContentView: View {
    let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        Runner.onAppear { timer.upstream.connect().cancel() }
        return Text("Clock").onReceive(timer) { _ in print("tick") }
    }
}
