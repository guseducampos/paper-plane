import SwiftUI

struct ContentView: View {
    @State private var ticks = 0
    let timer = Timer.publish(every: 86_401, on: .main, in: .common).autoconnect()


    var body: some View {
        VStack {
            Text("\(ticks)")

        }
        .onReceive(timer) { _ in ticks += 1 }
    }
}
