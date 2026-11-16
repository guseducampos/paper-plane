import SwiftUI

struct ContentView: View {
    @State private var number = 1
    @State private var name = "b"

    var body: some View {
        VStack(alignment: .leading) {
            Picker("Number", selection: $number) {
                HStack { Text("A").tag(1) }
                Text("B").tag(1)
                Text("C").tag(2)
            }
            .pickerStyle(.radioGroup)
            Picker("Name", selection: $name) {
                Group {
                    Text("First").tag("a")
                    Text("Second").tag("b")
                }
                Section {
                    Text("Third").tag("c")
                }
            }
            .pickerStyle(.radioGroup)
        }
        .padding()
    }
}
