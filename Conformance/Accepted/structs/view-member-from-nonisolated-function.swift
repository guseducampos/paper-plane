import SwiftUI

struct ContentView: View {
    var title: String { "Hello" }
    var body: some View { Text(title) }
}

func read(_ view: ContentView) -> String {
    view.title
}

print(read(ContentView()))
