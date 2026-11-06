import SwiftUI

struct ContentView: View {
    @State private var notes = "line one\nline two"

    var body: some View {
        TextField("Notes", text: $notes, axis: .vertical)
            .frame(width: 200)
    }
}
