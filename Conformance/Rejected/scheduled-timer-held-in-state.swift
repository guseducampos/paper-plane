import SwiftUI

struct ContentView: View {
    @State private var ticks = 0
    @State private var timer: Timer?

    var body: some View {
        Text("\(ticks)")
            .onAppear {
                timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
                    ticks += 1
                }
            }
    }
}
