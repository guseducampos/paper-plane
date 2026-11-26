import SwiftUI

struct ContentView: View {
    let starts: [Int?] = [0, 1]

    var body: some View {
        VStack {
            ForEach(0..<2) { index in
                if var taps = starts[index] {
                    Button("Tap") {
                        taps += 1
                        print(taps)
                    }
                }
            }
        }
    }
}
