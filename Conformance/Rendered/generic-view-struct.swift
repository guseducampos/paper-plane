import SwiftUI

struct Card<Content: View>: View {
    let content: Content

    var body: some View {
        content.padding()
    }
}

struct ContentView: View {
    var body: some View {
        Card(content: Text("Hello"))
    }
}
