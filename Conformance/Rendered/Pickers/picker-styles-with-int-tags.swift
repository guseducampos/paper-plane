import SwiftUI

struct ContentView: View {
    @State private var size = 1
    @State private var flavor = 2

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Picker("Size", selection: $size) {
                Text("Small").tag(0)
                Text("Medium").tag(1)
                Text("Large").tag(2)
            }
            .pickerStyle(.segmented)
            Picker("Flavor", selection: $flavor) {
                Text("Vanilla").tag(0)
                Text("Chocolate").tag(1)
                Text("Strawberry").tag(2)
            }
            .pickerStyle(.radioGroup)
            Picker("Menu", selection: $size) {
                Text("Small").tag(0)
                Text("Medium").tag(1)
                Text("Large").tag(2)
            }
            .pickerStyle(.menu)
            Picker("Default", selection: $flavor) {
                Text("Vanilla").tag(0)
                Text("Chocolate").tag(1)
                Text("Strawberry").tag(2)
            }
            Picker("Inline", selection: $size) {
                Text("Small").tag(0)
                Text("Medium").tag(1)
            }
            .pickerStyle(.inline)
        }
        .padding()
        .frame(width: 360)
    }
}
