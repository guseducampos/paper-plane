import SwiftUI

struct Inner: View {
    @State var title = "a"
    var body: some View { Text(title) }
}

struct Row: View {
    let run: () -> Void
    var body: some View { Button("Go") { run() } }
}

struct ContentView: View {
    var body: some View {
        Row(run: { print(Inner().title) })
    }
}
