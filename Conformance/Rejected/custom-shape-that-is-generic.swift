import SwiftUI

struct Bar<T>: Shape {
    let value: T
    func path(in rect: CGRect) -> Path { Path(rect) }
}

struct ContentView: View {
    var body: some View {
        Bar(value: 1).fill(.red)
    }
}
