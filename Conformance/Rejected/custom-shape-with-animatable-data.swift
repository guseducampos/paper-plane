import SwiftUI

struct Bar: Shape {
    var height: Double
    var animatableData: Double {
        get { height }
        set { height = newValue }
    }
    func path(in rect: CGRect) -> Path { Path(rect) }
}

struct ContentView: View {
    var body: some View {
        Bar(height: 1).fill(.red)
    }
}
