import SwiftUI

@MainActor
@Observable
final class Feed {
    var posts: [String] = []
    var isLoading = false

    var loads = 0

    func load() async {
        isLoading = true
        try? await Task.sleep(for: .milliseconds(5))
        loads += 1
        posts = ["first", "second", "load \(loads)"]
        isLoading = false
    }
}

struct ContentView: View {
    @State private var feed = Feed()

    var body: some View {
        VStack {
            if feed.isLoading {
                Text("Loading")
            }
            ForEach(feed.posts, id: \.self) { post in
                Text(post)
            }
            Button("Reload") {
                feed.posts = []
                Task { await feed.load() }
            }
        }
        .task { await feed.load() }
    }
}
