import SwiftUI

protocol Figure { var title: String { get } }

struct ContentView: View {
    let shapes: [any Figure] = []

    var body: some View {
        ForEach(shapes, id: \.self) { shape in
            Text(shape.title)
        }
    }
}
