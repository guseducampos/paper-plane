import SwiftUI

struct Bar: Shape {
    func path(in rect: CGRect) -> Path {
        print(rect.width)
        return Path(rect)
    }
}

struct ContentView: View {
    var body: some View {
        Bar().fill(.red)
    }
}
