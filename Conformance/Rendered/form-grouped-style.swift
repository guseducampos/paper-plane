import SwiftUI

struct ContentView: View {
    @State private var name = "Ada"
    @State private var notifies = true
    @State private var count = 2

    var body: some View {
        Form {
            Section("Profile") {
                TextField("Name", text: $name)
                Toggle("Notifications", isOn: $notifies)
            }
            Section {
                Stepper("Count: \(count)", value: $count)
                LabeledContent("Plan", value: "Pro")
            } footer: {
                Text("Changes apply at once.")
            }
        }
        .formStyle(.grouped)
        .frame(width: 380, height: 320)
    }
}
