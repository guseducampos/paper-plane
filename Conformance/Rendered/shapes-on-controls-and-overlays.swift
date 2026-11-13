import SwiftUI

struct ContentView: View {
    @State private var on = true

    var body: some View {
        VStack(alignment: .leading) {
            Text("Overlay").padding(6).overlay(.red.opacity(0.4), in: Circle())
            Button("Clipped button") { }.clipShape(Capsule())
            Toggle("Toggle", isOn: $on)
                .contentShape(Rectangle())
                .overlay(.blue.opacity(0.2), in: RoundedRectangle(cornerRadius: 4))
        }
        .padding()
    }
}
