import SwiftUI

struct ContentView: View {
    @State private var on = true
    @State private var name = "Ada"

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Toggle("Switch", isOn: $on).toggleStyle(.switch)
            Toggle("Checkbox", isOn: $on).toggleStyle(.checkbox)
            Toggle("Button", isOn: $on).toggleStyle(.button)
            Toggle("Automatic", isOn: $on).toggleStyle(.automatic)
            Label("Icon only", systemImage: "star").labelStyle(.iconOnly)
            Label("Title only", systemImage: "star").labelStyle(.titleOnly)
            Label("Both", systemImage: "star").labelStyle(.titleAndIcon)
            Label("Automatic", systemImage: "star").labelStyle(.automatic)
            TextField("Plain", text: $name).textFieldStyle(.plain)
            TextField("Rounded", text: $name).textFieldStyle(.roundedBorder)
            TextField("Square", text: $name).textFieldStyle(.squareBorder)
            TextField("Automatic", text: $name).textFieldStyle(.automatic)
        }
        .padding()
        .frame(width: 280)
    }
}
