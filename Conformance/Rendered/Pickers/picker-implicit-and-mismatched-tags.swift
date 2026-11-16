import SwiftUI

struct ContentView: View {
    @State private var plain = 2
    @State private var optional: Int? = 2
    @State private var overridden = 20
    @State private var number = 1.0
    @State private var strict: Int? = 1
    @State private var wrapped = 1
    @State private var missing = 7
    let values = [1, 2, 3]
    let one: Int? = 1

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Picker("Implicit", selection: $plain) {
                ForEach(values, id: \.self) { value in
                    Text("Value \(value)")
                }
            }
            .pickerStyle(.radioGroup)
            Picker("Implicit optional", selection: $optional) {
                ForEach(values, id: \.self) { value in
                    Text("Value \(value)")
                }
            }
            .pickerStyle(.radioGroup)
            Picker("Explicit inside", selection: $overridden) {
                ForEach(values, id: \.self) { value in
                    Text("Value \(value)").tag(value * 10)
                }
            }
            .pickerStyle(.radioGroup)
            Picker("Double", selection: $number) {
                Text("One").tag(1)
                Text("Two").tag(2)
            }
            .pickerStyle(.radioGroup)
            Picker("Strict", selection: $strict) {
                Text("One").tag(1, includeOptional: false)
                Text("Two").tag(2)
            }
            .pickerStyle(.radioGroup)
            Picker("Wrapped", selection: $wrapped) {
                Text("One").tag(one)
                Text("Two").tag(2)
            }
            .pickerStyle(.radioGroup)
            Picker("Missing", selection: $missing) {
                Text("One").tag(1)
                Text("Two").tag(2)
            }
            .pickerStyle(.segmented)
        }
        .padding()
        .frame(width: 360)
    }
}
