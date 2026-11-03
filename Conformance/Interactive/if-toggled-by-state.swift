import SwiftUI

struct ContentView: View {
    @State private var isOn = false

    var body: some View {
        VStack {
            Button("Toggle") { isOn = !isOn }
            if isOn {
                Text("Visible")
            } else {
                Text("Hidden")
                Text("Really hidden")
            }
        }
    }
}
