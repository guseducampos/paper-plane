import SwiftUI

enum Size: Hashable {
    case small, large

    static func == (lhs: Size, rhs: Size) -> Bool {
        true
    }
}

struct ContentView: View {
    @State private var size = Size.small
    var body: some View {
        Picker("Size", selection: $size) {
            Text("Small").tag(Size.small)
            Text("Large").tag(Size.large)
        }
    }
}
