import SwiftUI

enum Theme: String, CaseIterable, Identifiable {
    case system, light, dark
    var id: String { rawValue }
    var label: String { rawValue.capitalized }
}

struct ContentView: View {
    @State private var notifications = true
    @State private var sound = false
    @State private var volume = 0.5
    @State private var theme: Theme = .system
    @State private var username = "guest"
    @State private var fontSize = 14

    var body: some View {
        NavigationStack {
            Form {
                Section("Account") {
                    TextField("Username", text: $username)
                    LabeledContent("Plan", value: "Free")
                }
                Section("Notifications") {
                    Toggle("Enable notifications", isOn: $notifications)
                    Toggle("Sound", isOn: $sound)
                        .disabled(!notifications)
                    if sound {
                        Slider(value: $volume, in: 0...1)
                    }
                }
                Section("Appearance") {
                    Picker("Theme", selection: $theme) {
                        ForEach(Theme.allCases) { theme in
                            Text(theme.label).tag(theme)
                        }
                    }
                    Stepper("Font size: \(fontSize)", value: $fontSize, in: 10...24)
                }
                Section {
                    Button("Reset", role: .destructive) {
                        notifications = true
                        sound = false
                        volume = 0.5
                        theme = .system
                    }
                }
            }
            .navigationTitle("Settings")
        }
    }
}
