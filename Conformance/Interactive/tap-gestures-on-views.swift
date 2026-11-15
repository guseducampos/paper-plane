import SwiftUI

struct ContentView: View {
    @State private var taps = 0
    @State private var doubles = 0

    var body: some View {
        VStack(spacing: 20) {
            Text("Taps \(taps)")
                .padding()
                .background(Color.yellow)
                .onTapGesture {
                    taps += 1
                    print("tap", taps)
                }
            Text("Doubles \(doubles)")
                .padding()
                .background(Color.orange)
                .onTapGesture(count: 2) {
                    doubles += 1
                    print("double", doubles)
                }
        }
        .padding()
    }
}
