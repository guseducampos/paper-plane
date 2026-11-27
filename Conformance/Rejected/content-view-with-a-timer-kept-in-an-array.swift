import SwiftUI

struct ContentView: View {
    let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        Text("Clock")
            .onReceive(timer) { _ in print("tick") }
    }
}

struct Wrapper: View {
    let screens = [ContentView(), ContentView()]

    var body: some View {
        Text("\(screens.count)")
    }
}
