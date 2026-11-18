import SwiftUI

struct Card<Content: View>: View {
    let content: Content

    func framed(_ other: Content) -> some View {
        other.border(Color.red)
    }

    var body: some View {
        framed(Text("x"))
    }
}

struct ContentView: View {
    var body: some View { Card(content: Text("a")) }
}
