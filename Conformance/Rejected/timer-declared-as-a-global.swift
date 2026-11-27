import SwiftUI

let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

struct ContentView: View {
    @State private var seconds = 0

    var body: some View {
        Text("\(seconds)")
            .onReceive(timer) { _ in seconds += 1 }
    }
}
