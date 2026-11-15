import SwiftUI

struct Item {
    var done = false
    func isDone() -> Bool { done }
}

struct ContentView: View {
    @State private var item = Item()

    var body: some View {
        Toggle("Done", isOn: $item.isDone())
    }
}
