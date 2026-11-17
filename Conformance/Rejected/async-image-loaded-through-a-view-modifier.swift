import SwiftUI

struct Badge: ViewModifier {
    let url: URL?

    func body(content: Content) -> some View {
        AsyncImage(url: url) { inner in
            HStack {
                inner
                content
            }
        } placeholder: {
            ProgressView()
        }
    }
}

struct ContentView: View {
    var body: some View {
        AsyncImage(url: URL(string: "https://example.com/a.png")) { image in
            image.modifier(Badge(url: URL(string: "https://example.com/b.png")))
        } placeholder: {
            ProgressView()
        }
    }
}
