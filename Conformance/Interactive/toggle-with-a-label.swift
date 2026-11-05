import SwiftUI

struct ContentView: View {
    @State private var isBold = false
    @State private var taps = 0

    var body: some View {
        VStack {
            Toggle(isOn: $isBold) {
                Text("Bold \(taps)")
            }
            Button("Reset") {
                isBold = false
                taps += 1
            }
            if isBold {
                Text("Heavy").bold()
            } else {
                Text("Light")
            }
        }
    }
}
