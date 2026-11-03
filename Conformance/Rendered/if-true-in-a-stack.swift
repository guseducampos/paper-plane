import SwiftUI

struct ContentView: View {
    let isOn = true

    var body: some View {
        VStack {
            if isOn {
                Text("On")
            }
        }
    }
}
