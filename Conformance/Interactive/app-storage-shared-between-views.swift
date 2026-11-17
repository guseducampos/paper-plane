import SwiftUI

enum Theme: String {
    case light
    case dark
}

struct Badge: View {
    @AppStorage("r17.taps") private var taps = 0
    @AppStorage("r17.theme") private var theme = Theme.light

    var body: some View {
        Text("Badge \(taps) \(theme.rawValue)")
    }
}

struct Settings: View {
    @AppStorage("r17.name") private var name = "Ada"
    @AppStorage("r17.scale") private var scale = 1.5
    @AppStorage("r17.enabled") private var enabled = false

    var body: some View {
        VStack {
            Toggle("Enabled", isOn: $enabled)
            Button("Rename") { name += " Lovelace" }
            Text("\(name) \(scale, specifier: "%.1f") \(enabled ? "on" : "off")")
            Button("Grow") { scale += 0.5 }
        }
    }
}

struct ContentView: View {
    @AppStorage("r17.taps") private var taps = 0
    @AppStorage("r17.theme") private var theme = Theme.light

    var body: some View {
        VStack {
            Text("Taps \(taps)")
            Button("Tap") { taps += 1 }
            Button("Dark") { theme = .dark }
            Badge()
            Settings()
        }
    }
}
