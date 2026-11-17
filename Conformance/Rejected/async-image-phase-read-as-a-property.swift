import SwiftUI

struct ContentView: View {
    var body: some View {
        AsyncImage(url: URL(string: "https://example.com/a.png")) { phase in
            if let image = phase.image {
                image.resizable()
            } else {
                ProgressView()
            }
        }
    }
}
