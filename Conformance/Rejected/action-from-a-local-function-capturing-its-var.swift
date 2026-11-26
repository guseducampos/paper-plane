import SwiftUI

struct ContentView: View {
    @State private var label = "Start"

    var body: some View {
        func makeAction() -> () -> Void {
            var taps = 0
            return {
                taps += 1
                print(taps)
            }
        }
        return VStack {
            Text(label)
            Button("Tap", action: makeAction())
            Button("Rename") { label = "Renamed" }
        }
    }
}
