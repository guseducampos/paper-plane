import SwiftUI

extension View {
    func tint(_ generation: Int) -> some View { id(generation) }
}

struct ContentView: View {
    @State private var ticks = 0
    @State private var generation = 0
    let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        VStack {
            Text("\(ticks)")
            Button("Reset") { generation += 1 }
        }
        .onReceive(timer) { _ in ticks += 1 }
        .tint(generation)
    }
}
