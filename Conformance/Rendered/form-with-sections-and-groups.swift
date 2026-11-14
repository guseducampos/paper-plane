import SwiftUI

struct ContentView: View {
    @State private var notifications = true
    @State private var name = "Ada"

    var body: some View {
        Form {
            Section {
                TextField("Name", text: $name)
                Toggle("Notifications", isOn: $notifications)
            } header: {
                Text("Profile")
            }
            Section {
                Group {
                    Text("Version 1.0")
                    Text("Build 42")
                }
                .foregroundStyle(.secondary)
            } footer: {
                Text("About this app")
            }
            GroupBox {
                Text("Inside a box")
            }
        }
        .frame(width: 360, height: 420)
    }
}
