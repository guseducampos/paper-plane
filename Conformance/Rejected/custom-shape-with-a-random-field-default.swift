import SwiftUI

struct Seed {
    var offset = Double.random(in: 0...40)
}

struct Jagged: Shape {
    func path(in rect: CGRect) -> Path {
        Path(CGRect(x: Seed().offset, y: 0, width: rect.width, height: 4))
    }
}

struct ContentView: View {
    var body: some View {
        Jagged().fill(.red)
    }
}
