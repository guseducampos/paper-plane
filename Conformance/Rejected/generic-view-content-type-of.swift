import SwiftUI

struct Card<Content: View>: View {
    let content: Content

    var body: some View {
        Text("\(type(of: content))")
    }
}

struct ContentView: View {
    var body: some View { Card(content: Text("a")) }
}
