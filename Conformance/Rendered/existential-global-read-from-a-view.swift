import SwiftUI

protocol Figure {
    var title: String { get }
}

struct Square: Figure {
    var title: String { "square" }
}

let featured: any Figure = Square()

struct ContentView: View {
    var body: some View {
        Text(featured.title).padding()
    }
}
