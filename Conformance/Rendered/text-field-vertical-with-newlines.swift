import SwiftUI

struct ContentView: View {
    @State private var notes = "line one\nline two"

    var body: some View {
        VStack {
            TextField("Notes", text: $notes, axis: .vertical)
            Text(notes)
        }
        .frame(width: 200)
    }
}
