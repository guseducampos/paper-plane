import SwiftUI

struct ContentView: View {
    var body: some View {
        NavigationStack {
            NavigationLink("Open") {
                var taps = 0
                Button("Tap") {
                    taps += 1
                    print(taps)
                }
            }
        }
    }
}
