import SwiftUI

struct Item {
    var count = 0
    var isBig: Bool { count > 1 }
}

struct ContentView: View {
    @State private var item = Item()

    var body: some View {
        Toggle("Big", isOn: $item.isBig)
    }
}
