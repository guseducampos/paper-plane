import SwiftUI

struct Pair<Content: View>: View {
    let leading: Content
    let trailing: Content

    var body: some View { HStack { leading; trailing } }
}

struct ContentView: View {
    var body: some View {
        Pair(leading: Text("a"), trailing: Image(systemName: "star"))
    }
}
