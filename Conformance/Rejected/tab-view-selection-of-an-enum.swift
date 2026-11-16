import SwiftUI

enum Page: Hashable {
    case home
    case settings
}

struct ContentView: View {
    @State private var page = Page.home

    var body: some View {
        TabView(selection: $page) {
            Tab("Home", systemImage: "house", value: Page.home) {
                Text("Home")
            }
            Tab("Settings", systemImage: "gear", value: Page.settings) {
                Text("Settings")
            }
        }
    }
}
