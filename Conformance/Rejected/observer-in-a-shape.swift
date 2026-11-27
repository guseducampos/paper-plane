import SwiftUI

struct Wedge: Shape {
    var inset = 0.0 {
        didSet { print(inset) }
    }

    func path(in rect: CGRect) -> Path {
        Path(rect.insetBy(dx: inset, dy: inset))
    }
}

struct ContentView: View {
    var body: some View {
        Wedge().fill(.blue)
    }
}
