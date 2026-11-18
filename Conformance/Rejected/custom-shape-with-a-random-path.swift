import SwiftUI

struct Bar: Shape {
    func path(in rect: CGRect) -> Path { Path(CGRect(x: 0, y: 0, width: Double.random(in: 1...10), height: 4)) }
}

struct ContentView: View {
    var body: some View {
        Bar().fill(.red)
    }
}
