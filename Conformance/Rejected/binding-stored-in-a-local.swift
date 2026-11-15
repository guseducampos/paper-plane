import SwiftUI

struct ContentView: View {
    @State private var isOn = false

    var body: some View {
        let binding = $isOn
        Toggle("On", isOn: binding)
    }
}
