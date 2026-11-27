import SwiftUI

struct Clock: View {
    @State private var seconds = 0
    let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        Text("\(seconds)")
            .onReceive(timer) { _ in seconds += 1 }
    }
}

struct ContentView: View {
    var body: some View {
        Clock()
    }
}
