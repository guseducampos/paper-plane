import SwiftUI

struct ContentView: View {
    @State private var count = 0

    func me() -> ContentView {
        return self
    }

    var body: some View {
        Button("Add") { print(me().count) }
    }
}
