import SwiftUI

struct Row: View {
    @Binding var value: Int?

    var body: some View {
        Text("\(value ?? 0)")
    }
}

struct ContentView: View {
    @State private var scores: [String: Int] = ["a": 1]

    var body: some View {
        Row(value: $scores["a"])
    }
}
