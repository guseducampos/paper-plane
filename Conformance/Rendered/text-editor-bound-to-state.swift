import SwiftUI

struct ContentView: View {
    @State private var draft = "First line\nSecond line"

    var body: some View {
        VStack(alignment: .leading) {
            TextEditor(text: $draft)
                .font(.body)
                .frame(width: 220, height: 80)
            Text("\(draft.count) characters")
        }
        .padding()
    }
}
