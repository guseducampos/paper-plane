import SwiftUI

struct Item: Identifiable {
    let id: Double
}

struct ContentView: View {
    let items = [Item(id: 1)]

    var body: some View {
        Text("a")
    }
}
