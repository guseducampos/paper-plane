import SwiftUI

struct Inner: View {
    @State var text = "a"
    var body: some View { Text(text) }
}

struct Row: View {
    let value: String
    @State private var items = [1]
    var body: some View { Text("\(items.count)") }
}

struct ContentView: View {
    var body: some View {
        Row(value: Inner().text)
    }
}
