import SwiftUI

struct ContentView: View {
    let items = ["a", "b"]

    var body: some View {
        List {
            ForEach(items, id: \.self) { item in
                Text(item)
            }
            .onDelete(perform: nil)
        }
    }
}
