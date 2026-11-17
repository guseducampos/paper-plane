import SwiftUI

struct Highlighted: ViewModifier {
    func body(content: Content) -> some View {
        Color.yellow
            .frame(width: 80, height: 40)
            .overlay { content }
    }
}

struct Framed: ViewModifier {
    func body(content: Content) -> some View {
        Color.blue.opacity(0.2)
            .frame(width: 120, height: 50)
            .background { content }
    }
}

struct ContentView: View {
    var body: some View {
        VStack(spacing: 12) {
            Text("Hi").modifier(Highlighted())
            Circle().fill(.red).frame(width: 30, height: 30).modifier(Framed())
        }
        .padding()
    }
}
