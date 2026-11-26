import SwiftUI

struct Captioned: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding(4)
            .border(Color.blue)
        Text("caption")
            .font(.caption)
    }
}

struct ContentView: View {
    var body: some View {
        VStack(spacing: 8) {
            Button("Styled") {
            }
            .buttonStyle(Captioned())
            HStack {
                Button("Inline") {
                }
                .buttonStyle(Captioned())
            }
        }
        .padding()
    }
}
