import SwiftUI

struct Item {
    let name: String
}

struct ContentView: View {
    var body: some View {
        NavigationStack {
            NavigationLink(value: Item(name: "a")) {
                Text("Open")
            }
        }
    }
}
