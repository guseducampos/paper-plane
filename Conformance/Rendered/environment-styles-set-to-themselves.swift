import SwiftUI

struct ContentView: View {
    @State private var on = true

    var body: some View {
        VStack(alignment: .leading) {
            Toggle("Toggle", isOn: $on)
            Text("Background").padding(4).background(.background)
            Text("Secondary").foregroundStyle(.secondary)
            Toggle("Levels", isOn: $on).foregroundStyle(.red, .secondary, .tertiary)
            Text("Overlay")
                .padding(6)
                .background(Color.orange)
                .overlay(.ultraThinMaterial)
        }
        .padding()
        .backgroundStyle(.background)
        .foregroundStyle(.foreground)
    }
}
