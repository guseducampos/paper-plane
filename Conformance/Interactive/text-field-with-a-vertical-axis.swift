import SwiftUI

struct Note: View {
    let title: String
    @State private var text = ""

    var body: some View {
        VStack {
            TextField(text: $text, axis: .vertical) {
                Text(title)
            }
            Text(text)
        }
    }
}

struct ContentView: View {
    @State private var notes = ""

    var body: some View {
        VStack {
            TextField("Notes", text: $notes, axis: .vertical)
            Text(notes)
            Note(title: "Extra")
        }
        .frame(width: 240)
    }
}
