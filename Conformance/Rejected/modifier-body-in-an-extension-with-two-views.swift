import SwiftUI

struct Captioned: ViewModifier {
}

extension Captioned {
    func body(content: Content) -> some View {
        content
        Text("c")
    }
}

struct ContentView: View {
    var body: some View {
        Text("a").modifier(Captioned())
    }
}
