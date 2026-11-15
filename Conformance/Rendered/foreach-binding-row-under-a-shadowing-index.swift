import SwiftUI

struct Group {
    var names: [String]
}

struct ContentView: View {
    @State private var groups = [Group(names: ["a"]), Group(names: ["b", "c"])]

    var body: some View {
        VStack {
            ForEach(groups.indices, id: \.self) { index in
                ForEach($groups[index].names, id: \.self) { $name in
                    ForEach(0..<1, id: \.self) { index in
                        Text(name)
                    }
                }
            }
        }
        .padding()
    }
}
