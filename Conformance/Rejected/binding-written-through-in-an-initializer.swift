import SwiftUI

struct Row: View {
    @Binding var isOn: Bool

    init(isOn: Binding<Bool>) {
        self.isOn = true
        self._isOn = isOn
    }

    var body: some View {
        Toggle("Row", isOn: $isOn)
    }
}

struct ContentView: View {
    @State private var flag = false

    var body: some View {
        Row(isOn: $flag)
    }
}
