import SwiftUI

struct ContentView: View {
    @State private var loads = 0
    @State private var items = ["First"]

    var body: some View {
        List {
            ForEach(items, id: \.self) { Text($0) }
            Button("Add") { items.append("Item \(items.count + 1)") }
        }
        .refreshable {
            try? await Task.sleep(for: .milliseconds(20))
            loads += 1
            items.insert("Fresh \(loads)", at: 0)
        }
    }
}
