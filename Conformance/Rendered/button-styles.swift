import SwiftUI

struct ContentView: View {
    var body: some View {
        VStack(spacing: 8) {
            Button("Automatic") { }.buttonStyle(.automatic)
            Button("Bordered") { }.buttonStyle(.bordered)
            Button("Prominent") { }.buttonStyle(.borderedProminent)
            Button("Borderless") { }.buttonStyle(.borderless)
            Button("Plain") { }.buttonStyle(.plain)
            Button("Link") { }.buttonStyle(.link)
            Button("Accessory") { }.buttonStyle(.accessoryBar)
            Button("Action") { }.buttonStyle(.accessoryBarAction)
            HStack {
                Button("A") { }
                Button("B") { }
            }
            .buttonStyle(.bordered)
        }
        .padding()
    }
}
