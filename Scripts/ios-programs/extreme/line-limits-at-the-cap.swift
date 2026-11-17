import SwiftUI

struct ContentView: View {
    @State private var notes = "Notes"

    var body: some View {
        VStack {
            TextField("Notes", text: $notes, axis: .vertical)
                .lineLimit(1...50)
            TextField("More", text: $notes, axis: .vertical)
                .lineLimit(50, reservesSpace: true)
            Text("Fifty")
                .lineLimit(50...50)
        }
    }
}
