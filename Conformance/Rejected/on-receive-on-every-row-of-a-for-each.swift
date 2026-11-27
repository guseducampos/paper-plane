import SwiftUI

struct ContentView: View {
    @State private var ticks = 0
    let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    var body: some View {
        ScrollView {
            ForEach(0..<5000, id: \.self) { row in
                Text("\(row): \(ticks)")
                    .onReceive(timer) { _ in ticks += 1 }
            }
        }
    }
}
