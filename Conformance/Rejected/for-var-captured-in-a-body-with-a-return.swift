import SwiftUI

struct ContentView: View {
    var body: some View {
        var actions: [() -> Void] = []
        for var start in [0, 10] {
            start += 1
            actions.append {
                start += 1
                print(start)
            }
        }
        return Button("Tap", action: actions[0])
    }
}
