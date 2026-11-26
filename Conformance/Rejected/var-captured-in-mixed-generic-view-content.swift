import SwiftUI

struct Rows<Item: Hashable, Row: View>: View {
    let items: [Item]
    @ViewBuilder let row: (Item) -> Row
    var body: some View {
        VStack {
            ForEach(items, id: \.self) { item in row(item) }
        }
    }
}

struct ContentView: View {
    var body: some View {
        Rows(items: [1, 2]) { item in
            var taps = item
            Button("Tap") {
                taps += 1
                print(taps)
            }
        }
    }
}
