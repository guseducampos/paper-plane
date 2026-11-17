import SwiftUI

struct ContentView: View {
    @State private var on = true
    @State private var amount = 0.4

    var body: some View {
        VStack(alignment: .leading) {
            Toggle("Toggle", isOn: $on)
            Slider(value: $amount)
            Button("Button") {}
            Text("Background").padding(4).background(.background.secondary)
            Label("Label", systemImage: "star")
                .backgroundStyle(.background.tertiary)
            GroupBox("Box") {
                Text("Inside")
                Image(systemName: "star")
                    .background(.background.secondary)
            }
            .backgroundStyle(.background.secondary)
            Image(systemName: "star")
                .foregroundStyle(.background.secondary)
                .foregroundStyle(.background.secondary)
        }
        .padding()
        .backgroundStyle(.background.secondary)
        .backgroundStyle(.background.tertiary)
    }
}
