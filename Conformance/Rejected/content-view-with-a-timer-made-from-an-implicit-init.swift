import SwiftUI

struct ContentView: View {
    let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        Text("Clock")
            .onReceive(timer) { _ in print("tick") }
    }
}

struct Wrapper: View {
    var body: some View {
        let made: ContentView = .init()
        return made
    }
}
