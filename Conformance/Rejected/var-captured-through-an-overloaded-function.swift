import SwiftUI

func wrap(_ action: @escaping () -> Void, _ tag: Int) -> () -> Void { action }
func wrap(_ action: @escaping () -> Void, _ tag: String) -> () -> Void { action }

struct ContentView: View {
    var body: some View {
        var taps = 0
        let action = wrap({
            taps += 1
            print(taps)
        }, "tap")
        return Button("Tap", action: action)
    }
}
