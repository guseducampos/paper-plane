import SwiftUI

struct Item: Identifiable {
    fileprivate let id: Int
}

struct ContentView: View {
    let items = [Item(id: 1)]

    var body: some View {
        ForEach(items) { item in
            Text("a")
        }
    }
}
