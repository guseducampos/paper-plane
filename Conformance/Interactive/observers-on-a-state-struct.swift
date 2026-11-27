import SwiftUI

struct Settings {
    var name = "" {
        didSet { print("name", oldValue, "->", name) }
    }
    var enabled = false {
        willSet { print("enabled will be", newValue) }
        didSet { print("enabled was", oldValue) }
    }
    var changes = 0
    var level = 1 {
        didSet {
            changes += 1
            print("level", level, "changes", changes)
        }
    }
}

struct ContentView: View {
    @State private var settings = Settings()

    var body: some View {
        VStack(alignment: .leading) {
            TextField("Name", text: $settings.name)
            Toggle("Enabled", isOn: $settings.enabled)
            Button("Raise") { settings.level += 1 }
            Text("\(settings.name) \(settings.enabled ? "on" : "off") \(settings.level) \(settings.changes)")
        }
        .frame(width: 300)
    }
}
