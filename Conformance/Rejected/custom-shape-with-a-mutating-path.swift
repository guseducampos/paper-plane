import SwiftUI

struct Bar: Shape {
    var count = 0
    mutating func path(in rect: CGRect) -> Path {
        count += 1
        return Path(rect)
    }
}

struct ContentView: View {
    var body: some View {
        Bar().fill(.red)
    }
}
