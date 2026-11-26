import SwiftUI

func makeActions() -> [() -> Void] {
    var taps = 0
    return [{
        taps += 1
        print(taps)
    }]
}

struct ContentView: View {
    var body: some View {
        Button("Tap", action: makeActions()[0])
    }
}
