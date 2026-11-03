import SwiftUI

struct ContentView: View {
    let isOn = true

    var body: some View {
        if isOn {
            Text("On")
        } else {
            Text("Off")
        }
    }
}
