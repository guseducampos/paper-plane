import SwiftUI

struct ContentView: View {
    @State private var page = 0

    var body: some View {
        TabView(selection: $page) {
            Text("One").tabItem { Text("1") }.tag(0)
            Text("Two").tabItem { Text("2") }.tag(1)
        }
    }
}
