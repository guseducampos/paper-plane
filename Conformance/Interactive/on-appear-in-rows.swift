import SwiftUI

struct Row: View {
    let name: String

    var body: some View {
        Text(name)
            .onAppear { print("appear", name) }
            .onDisappear { print("disappear", name) }
    }
}

struct ContentView: View {
    @State private var names = ["a", "b"]

    var body: some View {
        VStack(spacing: 4) {
            ForEach(names, id: \.self) { name in
                Row(name: name)
            }
            Button("Add") { names.append("c\(names.count)") }
            Button("Remove first") { names.removeFirst() }
        }
        .padding()
    }
}
