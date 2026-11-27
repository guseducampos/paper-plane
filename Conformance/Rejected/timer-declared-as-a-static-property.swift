import SwiftUI

struct ContentView: View {
    @State private var seconds = 0
    static let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        Text("\(seconds)")
            .onReceive(Self.timer) { _ in seconds += 1 }
    }
}
