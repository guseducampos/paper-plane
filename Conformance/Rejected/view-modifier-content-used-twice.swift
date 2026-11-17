import SwiftUI

struct Doubled: ViewModifier {
    func body(content: Content) -> some View {
        HStack {
            content
            content.opacity(0.5)
        }
    }
}

struct ContentView: View {
    var body: some View {
        Text("Echo").modifier(Doubled())
    }
}
