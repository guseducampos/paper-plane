import SwiftUI

extension View {
    func padding(twice: Bool) -> some View { VStack { self; self } }
}

struct ContentView: View {
    @State private var ticks = 0
    let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        Text("\(ticks)")
            .onReceive(timer) { _ in ticks += 1; print(ticks) }
            .padding(twice: true)
    }
}
