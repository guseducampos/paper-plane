import SwiftUI

struct Group {
    var names: [String]
}

struct ContentView: View {
    @State private var groups = [Group(names: ["a"]), Group(names: ["b"])]

    var body: some View {
        VStack {
            ForEach(groups.indices, id: \.self) { index in
                ForEach($groups[index].names, id: \.self) { $name in
                    Button("Mark \(name)") {
                        let index = 0
                        name += "!"
                        print(index, groups[0].names, groups[1].names)
                    }
                }
            }
        }
        .padding()
    }
}
