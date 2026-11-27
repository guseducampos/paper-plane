import SwiftUI

struct ContentView: View {
    let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        Text("Clock")
            .onReceive(timer) { _ in print("tick") }
    }
}

extension ContentView {
    static func make() -> ContentView {
        ContentView.init()
    }
}
