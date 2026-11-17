import SwiftUI

struct ContentView: View {
    @State private var notes = "One line of notes"
    @State private var long = "A longer note that wraps over several lines because it keeps going and going without stopping at all"

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            TextField("Notes", text: $notes, axis: .vertical)
                .lineLimit(2...4)
                .border(Color.gray)
            TextField("Long", text: $long, axis: .vertical)
                .lineLimit(1...2)
                .border(Color.gray)
            Text("Reserved space for three lines")
                .lineLimit(3, reservesSpace: true)
                .background(Color.yellow)
            Text("No reserve")
                .lineLimit(3, reservesSpace: false)
                .background(Color.mint)
            Text(long)
                .lineLimit(2...2)
        }
        .frame(width: 260)
        .padding()
    }
}
