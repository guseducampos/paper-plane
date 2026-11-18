import SwiftUI

struct Plain<Content: View>: View {
    let content: Content

    var body: Content { content }
}

struct ContentView: View {
    var body: some View { Plain(content: Text("a")) }
}
