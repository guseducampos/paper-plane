import SwiftUI

struct Option: Identifiable {
    var id: String
    var on: Bool
}

struct Line: View {
    @Binding var option: Option

    var body: some View {
        Toggle(option.id, isOn: $option.on)
    }
}

struct ContentView: View {
    @State private var names = ["Ada", "Grace"]
    @State private var options = [Option(id: "wifi", on: true), Option(id: "sound", on: false)]

    var body: some View {
        VStack(alignment: .leading) {
            ForEach($names, id: \.self) { $name in
                TextField("Name", text: $name)
            }
            ForEach($options) { $option in
                Line(option: $option)
            }
            ForEach($options, id: \.id) { option in
                Toggle("Again", isOn: option.on)
            }
            List($options) { $option in
                Text(option.id)
            }
            .frame(height: 80)
        }
        .padding()
        .frame(width: 300)
    }
}
