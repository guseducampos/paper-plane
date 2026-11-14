import SwiftUI

struct ContentView: View {
    @State private var notifications = true
    @State private var sounds = false
    @State private var volume = 0.6
    @State private var fontSize = 14
    @State private var nickname = "ada"

    var body: some View {
        Form {
            Section("General") {
                Toggle("Notifications", isOn: $notifications)
                Toggle("Sounds", isOn: $sounds)
                TextField("Nickname", text: $nickname)
            }
            Section("Display") {
                Slider(value: $volume, in: 0...1)
                Stepper("Font size: \(fontSize)", value: $fontSize, in: 10...24)
                if notifications {
                    Label("You will get alerts", systemImage: "bell.badge")
                        .foregroundStyle(.secondary)
                }
            }
        }
        .formStyle(.columns)
        .padding()
        .frame(width: 340)
    }
}
