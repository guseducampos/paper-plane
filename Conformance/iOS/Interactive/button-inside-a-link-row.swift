import SwiftUI

struct Post: Identifiable, Hashable {
    let id: Int
    let text: String
}

struct PostRow: View {
    let post: Post
    let boosts: Int
    let boost: () -> Void

    var body: some View {
        HStack {
            Text(post.text)
            Spacer()
            Button("Boost \(boosts)", action: boost)
                .buttonStyle(.borderless)
        }
    }
}

struct ContentView: View {
    @State private var boosts = [0, 0]
    private let posts = [Post(id: 0, text: "First"), Post(id: 1, text: "Second")]

    var body: some View {
        NavigationStack {
            List(posts) { post in
                NavigationLink(value: post) {
                    PostRow(post: post, boosts: boosts[post.id]) {
                        boosts[post.id] += 1
                        print("boosted", post.id)
                    }
                }
            }
            .navigationTitle("Home")
            .navigationDestination(for: Post.self) { post in
                Text("Thread \(post.text)")
            }
        }
    }
}
