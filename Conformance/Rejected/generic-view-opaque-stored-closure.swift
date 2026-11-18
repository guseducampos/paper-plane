import SwiftUI

struct Card: View {
    let content: () -> some View

    var body: some View { content() }
}

struct ContentView: View {
    var body: some View { Card { Text("a") } }
}
