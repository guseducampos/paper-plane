import SwiftUI

struct ContentView: View {
    @State private var letter: Character = "a"

    var body: some View {
        TabView(selection: $letter) {
            Text("A").tabItem { Text("A") }.tag(Character("a"))
            Text("B").tabItem { Text("B") }.tag(Character("b"))
        }
    }
}
