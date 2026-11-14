import SwiftUI

struct ContentView: View {
    @State private var notes = ""
    @State private var summary = "One line"

    var body: some View {
        VStack(spacing: 12) {
            TextField("Notes", text: $notes, axis: .vertical)
                .lineLimit(4)
            TextField("Summary", text: $summary, axis: .vertical)
                .lineLimit(2)
        }
        .padding()
        .frame(width: 280)
    }
}
