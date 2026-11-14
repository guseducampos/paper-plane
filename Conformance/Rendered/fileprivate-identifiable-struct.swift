import SwiftUI

fileprivate struct Item: Identifiable {
    fileprivate let id: Int
    let name: String
}

struct ContentView: View {
    fileprivate let items = [Item(id: 1, name: "One"), Item(id: 2, name: "Two")]

    var body: some View {
        VStack {
            ForEach(items) { item in
                Text(item.name)
            }
        }
        .padding()
    }
}
