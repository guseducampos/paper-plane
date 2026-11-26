import SwiftUI

struct ContentView: View {
    @State private var label = "Start"

    func makeAction() -> () -> Void {
        var taps = 0
        return {
            taps += 1
            print(taps)
        }
    }

    var body: some View {
        VStack {
            Text(label)
            Button("Tap", action: makeAction())
            Button("Rename") { label = "Renamed" }
        }
    }
}
