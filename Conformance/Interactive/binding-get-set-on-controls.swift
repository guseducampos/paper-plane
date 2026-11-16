import SwiftUI

struct ContentView: View {
    @State private var count = 0
    @State private var name = "ada"
    @State private var writes = 0

    var body: some View {
        VStack(spacing: 8) {
            Text("Count \(count), name \(name), writes \(writes)")
            Toggle("Has items", isOn: Binding(
                get: { count > 0 },
                set: { isOn in
                    writes += 1
                    count = isOn ? 3 : 0
                    print("toggle \(isOn) count \(count)")
                }
            ))
            TextField("Name", text: Binding(get: { name }, set: { newValue in
                name = newValue
            }))
            Button("Add") {
                count += 1
                print("add \(count) \(name)")
            }
        }
        .padding()
        .frame(width: 260)
    }
}
