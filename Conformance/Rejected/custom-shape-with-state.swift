import SwiftUI

struct Bar: Shape {
    @State var height = 1.0
    func path(in rect: CGRect) -> Path { Path(rect) }
}

struct ContentView: View {
    var body: some View {
        Bar().fill(.red)
    }
}
