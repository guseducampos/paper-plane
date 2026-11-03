import SwiftUI

struct Row: View {
    let count: Int

    var label: String {
        "Items: " + String(count)
    }

    var body: some View {
        Text(label)
    }
}

struct ContentView: View {
    var body: some View {
        Row(count: 4)
    }
}
