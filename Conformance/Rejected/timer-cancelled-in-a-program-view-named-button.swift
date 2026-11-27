import SwiftUI

struct Button: View {
    let title: String
    let action: () -> Void

    init(_ title: String, action: @escaping () -> Void) {
        self.title = title
        self.action = action
        action()
    }

    var body: some View { Text(title) }
}

struct ContentView: View {
    let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        VStack {
            Button("Stop") { timer.upstream.connect().cancel() }
        }
        .onReceive(timer) { _ in print("tick") }
    }
}
