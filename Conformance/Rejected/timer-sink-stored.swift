import SwiftUI

struct ContentView: View {
    @State private var ticks = 0
    let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        Text("\(ticks)")
            .onAppear {
                _ = timer.sink { _ in ticks += 1 }
            }
    }
}
