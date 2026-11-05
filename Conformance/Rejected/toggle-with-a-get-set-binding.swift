import SwiftUI

struct ContentView: View {
    @State private var isOn = false

    var body: some View {
        Toggle("Custom", isOn: Binding(get: { isOn }, set: { isOn = $0 }))
    }
}
