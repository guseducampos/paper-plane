import SwiftUI

struct Panel<Content: View>: View {
    let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        VStack { content() }
    }
}

struct ContentView: View {
    var body: some View { Panel { Text("a") } }
}
