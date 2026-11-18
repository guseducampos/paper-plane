import SwiftUI

struct Board<Content: View>: View {
    let cells: [String: Content]

    var body: some View { Text("\(cells.count)") }
}

struct ContentView: View {
    var body: some View { Board(cells: ["a": Text("a")]) }
}
