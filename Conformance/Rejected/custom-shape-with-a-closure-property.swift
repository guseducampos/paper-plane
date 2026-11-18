import SwiftUI

struct Bar: Shape {
    let size: () -> Double
    func path(in rect: CGRect) -> Path { Path(CGRect(x: 0, y: 0, width: size(), height: 4)) }
}

struct ContentView: View {
    var body: some View {
        Bar(size: { 4 }).fill(.red)
    }
}
