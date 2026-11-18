import SwiftUI

struct Card<Content: View>: View {
    let title: String

    var body: some View { Text(title) }
}

struct ContentView: View {
    var body: some View {
        Card(title: "a")
    }
}
