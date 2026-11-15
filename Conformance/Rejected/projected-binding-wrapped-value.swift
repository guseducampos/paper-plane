import SwiftUI

struct Item {
    var done = false
}

struct ContentView: View {
    @State private var item = Item()

    var body: some View {
        Text("\($item.done.wrappedValue)")
    }
}
