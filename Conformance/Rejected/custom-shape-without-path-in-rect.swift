import SwiftUI

struct Bar: Shape {
    func path(in rect: CGRect, scale: Double) -> Path { Path(rect) }
}

struct ContentView: View {
    var body: some View {
        Bar().fill(.red)
    }
}
