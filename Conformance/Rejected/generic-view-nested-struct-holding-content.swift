import SwiftUI

struct Shelf<Content: View>: View {
    struct Holder {
        let content: Content
    }

    let holder: Holder

    var body: some View { holder.content }
}

struct ContentView: View {
    var body: some View { Shelf(holder: .init(content: Text("a"))) }
}
