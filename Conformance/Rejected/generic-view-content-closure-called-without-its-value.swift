import SwiftUI

struct Rows<Row: View>: View {
    let titles: [String]
    @ViewBuilder let row: (String) -> Row

    var body: some View {
        VStack { row() }
    }
}

struct ContentView: View {
    var body: some View {
        Rows(titles: ["a"]) { title in Text(title) }
    }
}
