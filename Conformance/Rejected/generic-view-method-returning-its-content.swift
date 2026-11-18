import SwiftUI

struct Card<Content: View>: View {
    let content: Content

    func make() -> Content { content }

    var body: some View {
        make().padding()
    }
}

struct ContentView: View {
    var body: some View { Card(content: Text("a")) }
}
