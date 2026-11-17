import SwiftUI

struct Framed: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(8)
            .background(Color.yellow.opacity(0.3))
    }
}

extension View {
    func cardStyle() -> some View {
        padding(6).border(Color.blue, width: 2)
    }
}

struct ContentView: View {
    let address: URL? = nil

    var body: some View {
        VStack(spacing: 12) {
            AsyncImage(url: address) { image in
                image.resizable()
            } placeholder: {
                Color.gray.frame(width: 60, height: 40)
            }
            .frame(width: 60, height: 40)
            .cardStyle()
            AsyncImage(url: address) { image in
                image.resizable()
            } placeholder: {
                Color.green.frame(width: 60, height: 40)
            }
            .frame(width: 60, height: 40)
            .modifier(Framed())
            VStack {
                Text("Inside")
                AsyncImage(url: address) { image in
                    image.resizable()
                } placeholder: {
                    Color.orange.frame(width: 60, height: 40)
                }
                .frame(width: 60, height: 40)
            }
            .cardStyle()
        }
        .padding()
    }
}
