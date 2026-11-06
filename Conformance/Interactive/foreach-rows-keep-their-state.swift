import SwiftUI

struct Row: View {
    let name: String
    @State private var taps = 0

    var body: some View {
        Button("\(name) \(taps)") { taps += 1 }
    }
}

struct ContentView: View {
    @State private var names = ["A", "B"]

    var body: some View {
        VStack {
            Button("Add") { names.append("C") }
            Button("Remove first") {
                var rest: [String] = []
                for index in 1..<names.count {
                    rest.append(names[index])
                }
                names = rest
            }
            ForEach(names, id: \.self) { name in
                Row(name: name)
            }
        }
    }
}
