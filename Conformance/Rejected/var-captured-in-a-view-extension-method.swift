import SwiftUI

extension View {
    func tapped() -> some View {
        var taps = 0
        return onTapGesture {
            taps += 1
            print(taps)
        }
    }
}

struct ContentView: View {
    var body: some View {
        Text("a").tapped()
    }
}
