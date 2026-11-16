import SwiftUI

final class Draft {
    var text = ""
}

struct Editor: View {
    @Bindable var draft: Draft

    var body: some View {
        TextField("Text", text: $draft.text)
    }
}

struct ContentView: View {
    @State private var draft = Draft()

    var body: some View {
        Editor(draft: draft)
    }
}
