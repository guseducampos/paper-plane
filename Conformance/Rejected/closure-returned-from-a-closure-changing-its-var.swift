import SwiftUI

func makeAction() -> () -> Void {
    let make = {
        var taps = 0
        return {
            taps += 1
            print(taps)
        }
    }
    return make()
}

struct ContentView: View {
    @State private var label = "Start"

    var body: some View {
        VStack {
            Text(label)
            Button("Tap", action: makeAction())
            Button("Rename") { label = "Renamed" }
        }
    }
}
