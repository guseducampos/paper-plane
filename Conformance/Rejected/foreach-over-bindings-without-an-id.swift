import SwiftUI

struct Item {
    var done = false
}

struct ContentView: View {
    @State private var items = [Item()]

    var body: some View {
        VStack {
            ForEach($items) { $item in
                Toggle("Done", isOn: $item.done)
            }
        }
    }
}
