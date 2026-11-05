import SwiftUI

struct ContentView: View {
    @State private var query = ""

    var body: some View {
        Text("Results")
            .searchable(text: $query)
    }
}
