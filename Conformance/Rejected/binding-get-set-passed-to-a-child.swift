import SwiftUI

struct Switch: View {
    @Binding var isOn: Bool

    var body: some View {
        Toggle("On", isOn: $isOn)
    }
}

struct ContentView: View {
    @State private var count = 0

    var body: some View {
        Switch(isOn: Binding(get: { count > 0 }, set: { count = $0 ? 1 : 0 }))
    }
}
