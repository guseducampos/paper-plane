import SwiftUI

struct ContentView: View {
    var body: some View {
        let isOn = true
        Toggle("On", isOn: $isOn)
    }
}
