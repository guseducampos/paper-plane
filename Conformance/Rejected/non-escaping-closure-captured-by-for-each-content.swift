import SwiftUI

struct ContentView: View {
    var body: some View {
        list(["a", "b"]) { Text($0) }
    }

    func list<Row: View>(_ items: [String], @ViewBuilder row: (String) -> Row) -> some View {
        VStack {
            ForEach(items, id: \.self) { item in
                row(item)
            }
        }
    }
}
