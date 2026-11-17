import SwiftUI

struct Doubled: ViewModifier {
    func show(_ view: Content) -> some View {
        view.padding(4)
    }

    func body(content: Content) -> some View {
        VStack {
            show(content)
            show(content)
        }
    }
}

struct ContentView: View {
    var body: some View {
        Text("Twice").modifier(Doubled())
    }
}
