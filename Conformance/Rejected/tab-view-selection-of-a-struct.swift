import SwiftUI

struct Page: Hashable {
    let number: Int
}

struct ContentView: View {
    @State private var page = Page(number: 0)
    var body: some View {
        TabView(selection: $page) {
            Text("One").tabItem { Text("1") }.tag(Page(number: 0))
        }
    }
}
