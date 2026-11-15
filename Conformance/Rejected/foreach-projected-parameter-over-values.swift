import SwiftUI

struct Item: Identifiable {
    var id: Int
    var done: Bool
}

struct ContentView: View {
    @State private var items = [Item(id: 1, done: false)]

    var body: some View {
        VStack {
            ForEach(items) { $item in
                Toggle("Done", isOn: $item.done)
            }
        }
    }
}
