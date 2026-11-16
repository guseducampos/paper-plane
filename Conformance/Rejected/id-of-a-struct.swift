import SwiftUI

struct Key: Hashable {
    var number = 0
}

struct ContentView: View {
    @State private var key = Key()

    var body: some View {
        Text("x")
            .id(key)
    }
}
