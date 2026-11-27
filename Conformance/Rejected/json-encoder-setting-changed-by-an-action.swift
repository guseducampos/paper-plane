import SwiftUI

let encoder = JSONEncoder()

struct ContentView: View {
    @State private var taps = 0

    var body: some View {
        VStack {
            Text(String(decoding: (try? encoder.encode(["a": 1])) ?? Data(), as: UTF8.self))
            Button("Pretty") { encoder.outputFormatting = .prettyPrinted }
            Button("Tap \(taps)") { taps += 1 }
        }
    }
}
