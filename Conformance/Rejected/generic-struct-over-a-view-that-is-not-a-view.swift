import SwiftUI

struct Holder<Content: View> {
    let content: Content
}

struct ContentView: View {
    let holder = Holder(content: Text("Hello"))

    var body: some View {
        holder.content
    }
}
