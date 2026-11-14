import SwiftUI

struct ContentView: View {
    @State private var on = true

    var body: some View {
        VStack {
            let on = "shadow"
            Text(on)
            Toggle("Enabled", isOn: $on)
        }
        .padding()
    }
}
