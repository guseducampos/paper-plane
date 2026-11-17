import SwiftUI

struct ContentView: View {
    @State private var elapsed = 0
    @State private var running = false
    @State private var laps: [Int] = []

    let timer = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    func format(_ seconds: Int) -> String {
        String(format: "%02d:%02d", seconds / 60, seconds % 60)
    }

    var body: some View {
        VStack(spacing: 24) {
            Text(format(elapsed))
                .font(.system(size: 64, design: .monospaced))
            HStack(spacing: 20) {
                Button(running ? "Pause" : "Start") {
                    running.toggle()
                }
                .buttonStyle(.borderedProminent)
                Button("Lap") {
                    laps.insert(elapsed, at: 0)
                }
                .disabled(!running)
                Button("Reset") {
                    elapsed = 0
                    running = false
                    laps = []
                }
            }
            List(Array(laps.enumerated()), id: \.offset) { index, lap in
                HStack {
                    Text("Lap \(laps.count - index)")
                    Spacer()
                    Text(format(lap)).monospacedDigit()
                }
            }
        }
        .padding()
        .onReceive(timer) { _ in
            if running { elapsed += 1 }
        }
    }
}
