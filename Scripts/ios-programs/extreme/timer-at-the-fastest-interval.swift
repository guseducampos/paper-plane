import SwiftUI

struct ContentView: View {
    @State private var ticks = 0
    let timer = Timer.publish(every: 0.01, on: .main, in: .common).autoconnect()

    var body: some View {
        Text("Ticks \(ticks)")
            .padding()
            .onReceive(timer) { _ in ticks += 1 }
    }
}
