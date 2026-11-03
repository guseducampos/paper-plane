import SwiftUI

struct Child: View {
    @Binding var v: Int
    var label: String { "x" }
    var body: some View { Text(label) }
}

struct Row: View {
    let value: String
    var body: some View { Text(value) }
}

struct ContentView: View {
    @State private var x = 0
    var body: some View {
        Row(value: Child(v: $x).label)
    }
}
