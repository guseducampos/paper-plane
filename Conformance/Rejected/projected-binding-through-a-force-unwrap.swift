import SwiftUI

struct Item {
    var done = false
}

struct ContentView: View {
    @State private var item: Item? = Item()

    var body: some View {
        Toggle("Done", isOn: $item!.done)
    }
}
