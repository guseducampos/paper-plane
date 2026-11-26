import SwiftUI

struct Captioned: ViewModifier {
    let caption: String
    let isShown: Bool

    func body(content: Content) -> some View {
        content
        let shown = caption.uppercased()
        if isShown {
            Text(shown)
        } else {
            Text("hidden")
        }
    }
}

struct Tinted: ViewModifier {
    let isStrong: Bool

    func body(content: Content) -> some View {
        let color = isStrong ? Color.orange : Color.gray
        return content
            .padding(4)
            .background(color)
    }
}

struct Framed: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        let width = 2.0
        configuration.label
            .padding(6)
            .border(Color.blue, width: width)
    }
}

struct ContentView: View {
    var body: some View {
        VStack(spacing: 8) {
            Text("first").modifier(Captioned(caption: "under", isShown: true))
            Text("second").modifier(Captioned(caption: "under", isShown: false))
            Text("tinted").modifier(Tinted(isStrong: true))
            Button("Framed") {
            }
            .buttonStyle(Framed())
        }
        .padding()
    }
}
