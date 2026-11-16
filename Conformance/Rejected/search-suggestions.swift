import SwiftUI

struct ContentView: View {
    @State private var query = ""

    var body: some View {
        NavigationStack {
            Text("Body")
                .searchable(text: $query)
                .searchSuggestions {
                    Text("Apple")
                }
        }
    }
}
