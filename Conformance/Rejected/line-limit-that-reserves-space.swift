import SwiftUI

struct ContentView: View {
    @State private var notes = ""

    var body: some View {
        TextField("Notes", text: $notes, axis: .vertical)
            .lineLimit(2...4)
    }
}
