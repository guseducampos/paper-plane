import SwiftUI

struct Option: Identifiable {
    var id: Int
    var label: String
    var on: Bool
}

struct Group: Identifiable {
    var id: Int
    var name: String
}

struct ContentView: View {
    @State private var options = [Option(id: 1, label: "a", on: true), Option(id: 2, label: "b", on: false)]
    @State private var groups = [Group(id: 1, name: "first")]
    @State private var tags = ["x", "y"]

    var body: some View {
        VStack {
            ForEach($options) { $option in
                ForEach($groups) { $options in
                    Text(option.label)
                    Toggle(options.name, isOn: $option.on)
                }
            }
            ForEach($tags, id: \.self) { $tags in
                Text(tags)
            }
        }
        .padding()
    }
}
