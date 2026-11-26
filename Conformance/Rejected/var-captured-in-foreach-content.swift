import SwiftUI

struct ContentView: View {
    let days = ["Mon", "Tue"]

    var body: some View {
        ForEach(days, id: \.self) { day in
            var taps = 0
            Button(day) {
                taps += 1
                print(taps)
            }
        }
    }
}
