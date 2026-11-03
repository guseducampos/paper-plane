import SwiftUI

struct Row: View {
    @Binding var value: Int

    var body: some View {
        Text("a")
    }
}

struct ContentView: View {
    var total = 1

    var body: some View {
        Row(value: $total)
    }
}
