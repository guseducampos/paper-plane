import SwiftUI

struct Row: View {
    @Binding var value: String

    var body: some View {
        Text(value)
    }
}

struct Item {
    var count = 0
}

struct ContentView: View {
    @State private var items = [Item()]

    var body: some View {
        Row(value: $items[0].count)
    }
}
