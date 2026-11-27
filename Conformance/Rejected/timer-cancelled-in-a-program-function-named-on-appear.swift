import SwiftUI

enum Runner {
    static func onAppear(_ work: () -> Void) { work() }
}

struct ContentView: View {
    let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    init() {
        Runner.onAppear { timer.upstream.connect().cancel() }
    }

    var body: some View {
        Text("Clock").onReceive(timer) { _ in print("tick") }
    }
}
