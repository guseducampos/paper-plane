import SwiftUI

func poke(_ view: ContentView) { view.bump() }

struct ContentView: View {
    @State private var count = 0

    func bump() { count += 1 }

    var body: some View {
        Button("\(count)") { poke(self) }
    }
}
