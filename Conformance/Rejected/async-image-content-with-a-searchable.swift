import SwiftUI

struct ContentView: View {
    @State private var query = ""
    var body: some View {
        NavigationStack {
            AsyncImage(url: URL(string: "https://example.com/a.png")) { image in
                image
                    .resizable()
                .searchable(text: $query)
            } placeholder: {
                ProgressView()
            }
        }
    }
}
