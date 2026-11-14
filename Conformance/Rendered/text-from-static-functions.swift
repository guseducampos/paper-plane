import SwiftUI

enum Theme {
    static func title(_ text: String) -> Text { Text(text).bold() }
    static let note = Text("note").italic()
}

struct Row: View {
    let label: String
    var body: some View { Text(label) }
}

struct ContentView: View {
    static func badge() -> Text { Text("badge").bold() }
    var body: some View {
        VStack {
            ContentView.badge()
            Theme.title("title")
            Theme.note
            Row(label: "row").padding(2)
        }
        .padding()
    }
}
