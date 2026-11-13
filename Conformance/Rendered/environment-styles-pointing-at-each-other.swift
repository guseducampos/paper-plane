import SwiftUI

struct ContentView: View {
    @State private var on = true

    var body: some View {
        VStack(alignment: .leading) {
            Text("Foreground").foregroundStyle(.foreground)
            Text("Background").padding(4).background(.background)
            Text("Secondary").foregroundStyle(.secondary)
            Toggle("Toggle", isOn: $on)
            VStack {
                Text("Nested").padding(4).background(.background)
                Toggle("Inner", isOn: $on).foregroundStyle(.secondary)
            }
            .backgroundStyle(.secondary)
        }
        .padding()
        .foregroundStyle(.background)
        .backgroundStyle(.foreground)
    }
}
