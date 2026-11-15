import SwiftUI

struct Tag {
    let label: String
}

struct Item {
    let tag: Tag
}

let items = [Item(tag: Tag(label: "a"))]

struct ContentView: View {
    var body: some View {
        VStack {
            ForEach(items, id: \.tag.label) { item in
                Text(item.tag.label)
            }
        }
    }
}
