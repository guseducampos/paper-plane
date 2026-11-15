import SwiftUI

struct Group {
    var names: [String]
}

struct ContentView: View {
    @State private var groups = [Group(names: ["a", "b"])]

    var body: some View {
        VStack {
            ForEach($groups[groups.count - 1].names, id: \.self) { $name in
                TextField("Name", text: $name)
            }
        }
    }
}
