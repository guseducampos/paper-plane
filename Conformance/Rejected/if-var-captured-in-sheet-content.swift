import SwiftUI

struct ContentView: View {
    @State private var isShown = false
    let start: Int? = 0

    var body: some View {
        Text("a")
            .sheet(isPresented: $isShown) {
                if var taps = start {
                    Button("Tap") {
                        taps += 1
                        print(taps)
                    }
                }
            }
    }
}
