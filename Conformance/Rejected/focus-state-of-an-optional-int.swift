import SwiftUI

struct ContentView: View {
    @FocusState private var row: Int?
    @State private var name = ""

    var body: some View {
        TextField("Name", text: $name).focused($row, equals: 0)
    }
}
