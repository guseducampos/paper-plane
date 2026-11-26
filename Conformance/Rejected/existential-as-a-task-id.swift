import SwiftUI

protocol Figure { var title: String { get } }
struct Square: Figure { var title: String { "s" } }

struct ContentView: View {
    @State private var shape: any Figure = Square()

    var body: some View {
        Text(shape.title)
            .task(id: shape) { print("ran") }
    }
}
