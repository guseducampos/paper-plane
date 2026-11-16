import SwiftUI

enum Screen: Hashable {
    case home, search, profile
}

struct ContentView: View {
    @State private var screen = Screen.search
    @State private var page = 2
    let pages = ["One", "Two", "Three"]

    var body: some View {
        VStack {
            TabView(selection: $screen) {
                Text("Home screen")
                    .tabItem { Label("Home", systemImage: "house") }
                    .tag(Screen.home)
                Text("Search screen")
                    .tabItem { Label("Search", systemImage: "magnifyingglass") }
                    .tag(Screen.search)
                Text("Profile screen")
                    .tabItem { Label("Profile", systemImage: "person") }
                    .tag(Screen.profile)
            }
            .frame(width: 360, height: 160)
            TabView(selection: $page) {
                ForEach(pages.indices, id: \.self) { index in
                    Text("Page \(pages[index])")
                        .tabItem { Text(pages[index]) }
                        .tag(index)
                }
            }
            .frame(width: 360, height: 160)
        }
    }
}
