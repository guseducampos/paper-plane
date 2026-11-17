import SwiftUI

struct ContentView: View {
    var body: some View {
        AsyncImage(url: URL(string: "https://example.com/a.png")) { image in
            image
                .resizable()
                .onAppear { print(image) }
        } placeholder: {
            ProgressView()
        }
    }
}
