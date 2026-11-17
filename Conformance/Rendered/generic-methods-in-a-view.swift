import SwiftUI

struct Tag: Identifiable {
    let id: Int
    let name: String
}

struct ContentView: View {
    let tags = [Tag(id: 1, name: "red"), Tag(id: 2, name: "blue")]
    let scores = [3, 5, 8]

    func summary<T>(_ items: [T]) -> String {
        "\(items.count) items"
    }

    func lastID<T: Identifiable>(_ items: [T]) -> String {
        items.last.map { "\($0.id)" } ?? "none"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(summary(tags))
            Text(summary(scores))
            Text("Last tag \(lastID(tags))")
        }
        .padding()
    }
}
