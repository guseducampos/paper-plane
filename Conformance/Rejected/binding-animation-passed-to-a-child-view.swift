import SwiftUI

struct Switch: View {
    @Binding var isOn: Bool
    var body: some View { Toggle("On", isOn: $isOn) }
}

struct ContentView: View {
    @State private var isOn = false
    var body: some View { Switch(isOn: $isOn.animation()) }
}
