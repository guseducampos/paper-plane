import SwiftUI

struct ContentView: View {
    @State private var ticks = 0
    @State private var generation = 0
    let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        VStack {
            Text("\(ticks)")
                .onReceive(timer) { _ in ticks += 1 }
            Button("Reset") { generation += 1 }
        }
        .id(generation)
    }
}
