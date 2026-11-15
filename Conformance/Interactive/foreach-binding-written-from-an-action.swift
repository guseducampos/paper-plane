import SwiftUI

struct Tag: Identifiable {
    let id: Int
    var name: String
    var pinned: Bool
    var hits: Int
}

struct ContentView: View {
    @State private var tags = [Tag(id: 1, name: "home", pinned: false, hits: 0), Tag(id: 2, name: "work", pinned: true, hits: 3)]

    var body: some View {
        VStack {
            ForEach($tags) { $tag in
                HStack {
                    Text("\(tag.name) \(tag.hits) \(tag.pinned ? "pinned" : "loose")")
                    Button("Pin") { tag.pinned.toggle() }
                    Button("Hit") {
                        tag.hits += 1
                        tag.name += "+"
                    }
                }
            }
        }
        .frame(width: 300)
    }
}
