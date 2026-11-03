import SwiftUI

struct Binding {}

struct Row: View {
    @Binding var value: Int
    var body: some View { Text("a") }
}

struct ContentView: View {
    @State private var total = 1
    var body: some View { Row(value: $total) }
}
