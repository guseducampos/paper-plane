import SwiftUI

struct ContentView: View {
    var body: some View {
        NavigationStack {
            AsyncImage(url: URL(string: "https://example.com/a.png")) { image in
                image
                    .resizable()
                .navigationDestination(for: Int.self) { number in
                    Text("Item \(number)")
                }
            } placeholder: {
                ProgressView()
            }
        }
    }
}
