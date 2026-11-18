import SwiftUI

var scale = 1.0

struct Bar: Shape {
    func path(in rect: CGRect) -> Path { Path(rect.insetBy(dx: scale, dy: scale)) }
}

struct ContentView: View {
    var body: some View {
        Bar().fill(.red)
    }
}
