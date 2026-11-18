import SwiftUI

struct Bar: InsettableShape {
    var inset = 0.0
    func path(in rect: CGRect) -> Path { Path(rect.insetBy(dx: inset, dy: inset)) }
    func inset(by amount: CGFloat) -> Bar { Bar(inset: inset + amount) }
}

struct ContentView: View {
    var body: some View {
        Bar().fill(.red)
    }
}
