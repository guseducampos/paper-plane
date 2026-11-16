import SwiftUI

struct ContentView: View {
    @State private var query = ""

    var body: some View {
        List {
            Text("Row")
        }
        .searchable(text: $query)
    }
}
