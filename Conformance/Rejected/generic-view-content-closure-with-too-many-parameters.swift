import SwiftUI

struct Rows<Row: View>: View {
    let titles: [String]
    @ViewBuilder let row: (String) -> Row

    var body: some View {
        VStack { ForEach(titles, id: \.self) { title in row(title) } }
    }
}

struct ContentView: View {
    var body: some View {
        Rows(titles: ["a"]) { title, index in
            Text(title)
        }
    }
}
