import SwiftUI

struct Doubled: ViewModifier {
    func body(content: Content) -> some View {
        let copy = content
        return VStack {
            copy
            content
        }
    }
}

struct ContentView: View {
    var body: some View {
        Text("Twice").modifier(Doubled())
    }
}
