import SwiftUI

struct Theme {
    static let title = Text("Static title").bold()
    static let note: LocalizedStringResource = "Static note"
    static let tint = Color.orange
    static let face = Font.headline
}

struct ContentView: View {
    var body: some View {
        VStack {
            Theme.title
            Text("Plain").font(Theme.face)
            Text(Theme.note).foregroundStyle(Theme.tint)
        }
        .padding()
    }
}
