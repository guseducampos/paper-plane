import SwiftUI

enum Tick: Shape {
    case small

    func path(in rect: CGRect) -> Path { Path(rect) }
}

struct ContentView: View {
    var body: some View { Tick.small.fill(.red) }
}
