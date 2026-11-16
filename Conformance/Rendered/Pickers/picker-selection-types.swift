import SwiftUI

enum Mode: String, CaseIterable {
    case light, dark, system
}

struct Item: Identifiable {
    let id: Int
    let name: String
}

struct ContentView: View {
    @State private var name = "Bea"
    @State private var isOn = false
    @State private var mode = Mode.dark
    @State private var item = 20
    @State private var maybe: Mode? = nil
    @State private var code: String? = "b"
    let noMode: Mode? = nil
    let darkMode: Mode? = .dark
    let items = [Item(id: 10, name: "Ten"), Item(id: 20, name: "Twenty"), Item(id: 30, name: "Thirty")]

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Picker("Name", selection: $name) {
                Text("Ann").tag("Ann")
                Text("Bea").tag("Bea")
            }
            .pickerStyle(.radioGroup)
            Picker("Flag", selection: $isOn) {
                Text("Off").tag(false)
                Text("On").tag(true)
            }
            .pickerStyle(.segmented)
            Picker("Mode", selection: $mode) {
                ForEach(Mode.allCases, id: \.self) { mode in
                    Text(mode.rawValue).tag(mode)
                }
            }
            .pickerStyle(.radioGroup)
            Picker("Item", selection: $item) {
                ForEach(items) { item in
                    Text(item.name).tag(item.id)
                }
            }
            .pickerStyle(.segmented)
            Picker("Maybe", selection: $maybe) {
                Text("None").tag(noMode)
                Text("Light").tag(Mode.light)
                Text("Dark").tag(darkMode)
            }
            .pickerStyle(.radioGroup)
            Picker("Code", selection: $code) {
                Text("A").tag("a")
                Text("B").tag("b")
            }
            .pickerStyle(.segmented)
        }
        .padding()
        .frame(width: 360)
    }
}
