import SwiftUI

struct Boxed: ViewModifier {
    var body: some View {
        Text("a")
        Text("b")
    }
    func body(content: Content) -> some View { content }
}

struct ContentView: View {
    var body: some View { Text("x").modifier(Boxed()) }
}
