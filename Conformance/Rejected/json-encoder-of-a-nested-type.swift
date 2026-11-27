import SwiftUI

struct Item: Codable {
    let name: String
}

struct ContentView: View {
    struct JSONEncoder {
        let label = "mine"
    }

    var text: String {
        let data = try? JSONEncoder().encode(Item(name: "a"))
        return data == nil ? "none" : "some"
    }

    var body: some View {
        Text(text)
    }
}
