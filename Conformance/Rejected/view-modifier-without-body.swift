import SwiftUI

struct Framed: ViewModifier {
    func body(view: Content) -> some View {
        view.border(Color.red)
    }
}

struct ContentView: View {
    var body: some View {
        Text("Framed")
    }
}
