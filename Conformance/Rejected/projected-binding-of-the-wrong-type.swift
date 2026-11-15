import SwiftUI

struct Item {
    var count = 0
}

struct ContentView: View {
    @State private var item = Item()

    var body: some View {
        Toggle("Count", isOn: $item.count)
    }
}
