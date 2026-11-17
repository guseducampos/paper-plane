import SwiftUI

struct ContentView: View {
    var body: some View {
        NavigationStack {
            AsyncImage(url: URL(string: "https://example.com/a.png")) { image in
                image
                    .resizable()
                .toolbar {
                    Button("Share") {}
                }
            } placeholder: {
                ProgressView()
            }
        }
    }
}
