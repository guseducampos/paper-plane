import SwiftUI

struct Item {
    var done = false
}

struct ContentView: View {
    @State private var count = 3
    @State private var item = Item()

    var body: some View {
        VStack {
            Text("\($count.wrappedValue)")
            Text("\($item.done.wrappedValue)")
        }
    }
}
