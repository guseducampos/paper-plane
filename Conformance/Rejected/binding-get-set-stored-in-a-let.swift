import SwiftUI

struct ContentView: View {
    @State private var count = 0

    var body: some View {
        let isOn = Binding(get: { count > 0 }, set: { count = $0 ? 1 : 0 })
        Toggle("On", isOn: isOn)
    }
}
