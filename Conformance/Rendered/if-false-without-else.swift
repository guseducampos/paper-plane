import SwiftUI

struct ContentView: View {
    let isOn = false

    var body: some View {
        VStack {
            Text("Before")
            if isOn {
                Text("Hidden")
            }
            Text("After")
        }
    }
}
