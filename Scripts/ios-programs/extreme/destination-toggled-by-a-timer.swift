import SwiftUI

struct ContentView: View {
    @State private var showing = false
    @State private var ticks = 0
    let timer = Timer.publish(every: 0.01, on: .main, in: .common).autoconnect()

    var body: some View {
        NavigationStack {
            Text("Ticks \(ticks)")
                .navigationDestination(isPresented: $showing) {
                    Text("Shown at \(ticks)")
                }
        }
        .onReceive(timer) { _ in
            ticks += 1
            if ticks < 400 {
                showing.toggle()
            }
        }
    }
}
