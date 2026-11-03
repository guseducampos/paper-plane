import SwiftUI

struct Row: View {
    @Binding var value: String

    var body: some View {
        Text(value)
    }
}

struct ContentView: View {
    @State private var total = 1

    var body: some View {
        Row(value: $total)
    }
}
