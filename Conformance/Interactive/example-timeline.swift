import SwiftUI

struct Account: Hashable {
    let displayName: String
    let handle: String
    let tint: Color

    static let ana = Account(displayName: "Ana Ferreira", handle: "@ana@social.example", tint: .orange)
    static let ben = Account(displayName: "Ben Okafor", handle: "@ben@fosstodon.example", tint: .blue)
    static let chen = Account(displayName: "Chen Wei", handle: "@chen@mastodon.example", tint: .green)
    static let me = Account(displayName: "You", handle: "@you@social.example", tint: .purple)
}

struct Post: Identifiable, Hashable {
    let id: Int
    let author: Account
    let content: String
    let age: String
    var boosts: Int
    var favorites: Int
    var replies: Int
    var isBoosted = false
    var isFavorited = false

    static let samples: [Post] = [
        Post(id: 1, author: .ana, content: "Shipped a tiny SwiftUI app today. Value types for state make it so much easier to follow.", age: "5m", boosts: 12, favorites: 48, replies: 3),
        Post(id: 2, author: .ben, content: "Reminder: take a walk, drink some water, and close a few of those browser tabs.", age: "1h", boosts: 30, favorites: 120, replies: 14),
        Post(id: 3, author: .chen, content: "Does anyone have a favorite approach to pagination in a timeline? Cursor based feels right.", age: "2h", boosts: 4, favorites: 9, replies: 21),
        Post(id: 4, author: .ana, content: "Coffee number three. Compiling.", age: "1d", boosts: 1, favorites: 15, replies: 0),
    ]
}

struct AvatarView: View {
    let account: Account
    var size: Double = 44

    var body: some View {
        RoundedRectangle(cornerRadius: size / 4)
            .fill(account.tint.gradient)
            .frame(width: size, height: size)
            .overlay {
                Text(String(account.displayName.prefix(1)))
                    .font(.system(size: size / 2, weight: .bold))
                    .foregroundStyle(.white)
            }
    }
}

struct PostRow: View {
    let post: Post
    let onBoost: () -> Void
    let onFavorite: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            AvatarView(account: post.author)
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(post.author.displayName).font(.headline)
                    Text(post.author.handle).font(.subheadline).foregroundStyle(.secondary).lineLimit(1)
                    Spacer()
                    Text(post.age).font(.caption).foregroundStyle(.secondary)
                    NavigationLink("Open", value: post.id)
                        .font(.caption)
                }
                Text(post.content)
                HStack(spacing: 24) {
                    Label("\(post.replies)", systemImage: "arrowshape.turn.up.left")
                        .foregroundStyle(.secondary)
                    actionButton("arrow.2.squarepath", count: post.boosts, isActive: post.isBoosted, activeColor: .green, action: onBoost)
                    actionButton(post.isFavorited ? "star.fill" : "star", count: post.favorites, isActive: post.isFavorited, activeColor: .yellow, action: onFavorite)
                }
                .font(.callout)
            }
        }
        .padding(.vertical, 8)
    }

    func actionButton(_ systemImage: String, count: Int, isActive: Bool, activeColor: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label("\(count)", systemImage: systemImage)
                .foregroundStyle(isActive ? activeColor : .secondary)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

struct PostDetailView: View {
    let post: Post

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    AvatarView(account: post.author, size: 64)
                    VStack(alignment: .leading) {
                        Text(post.author.displayName).font(.title2.bold())
                        Text(post.author.handle).foregroundStyle(.secondary)
                    }
                }
                Text(post.content).font(.title3)
                Text("Posted \(post.age) ago").foregroundStyle(.secondary)
                Divider()
                HStack(spacing: 32) {
                    StatColumn(value: post.boosts, title: "Boosts")
                    StatColumn(value: post.favorites, title: "Favorites")
                    StatColumn(value: post.replies, title: "Replies")
                }
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .navigationTitle("Post")
    }
}

struct StatColumn: View {
    let value: Int
    let title: String

    var body: some View {
        VStack {
            Text("\(value)").font(.headline)
            Text(title).font(.caption).foregroundStyle(.secondary)
        }
    }
}

struct ComposeView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var text = ""
    let onPost: (String) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("New Post").font(.headline)
            TextField("What's on your mind?", text: $text)
                .textFieldStyle(.roundedBorder)
            HStack {
                Text("\(500 - text.count)")
                    .foregroundStyle(text.count > 500 ? .red : .secondary)
                    .monospacedDigit()
                Spacer()
                Button("Cancel") { dismiss() }
                Button("Post") {
                    onPost(text)
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
                .disabled(text.isEmpty || text.count > 500)
            }
        }
        .padding()
        .frame(width: 400)
    }
}

struct ContentView: View {
    @State private var posts = Post.samples
    @State private var isComposing = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    HStack {
                        Text("\(posts.count) posts").foregroundStyle(.secondary)
                        Spacer()
                        Button("Compose", systemImage: "square.and.pencil") {
                            isComposing = true
                        }
                    }
                    .padding()
                    ForEach(posts) { post in
                        VStack(alignment: .leading, spacing: 0) {
                            PostRow(post: post, onBoost: { toggleBoost(post.id) }, onFavorite: { toggleFavorite(post.id) })
                            Divider().padding(.top, 8)
                        }
                        .padding(.horizontal)
                    }
                }
            }
            .navigationTitle("Home")
            .navigationDestination(for: Int.self) { id in
                if let post = posts.first(where: { $0.id == id }) {
                    PostDetailView(post: post)
                }
            }
            .sheet(isPresented: $isComposing) {
                ComposeView { text in
                    let next = (posts.map(\.id).max() ?? 0) + 1
                    posts.insert(Post(id: next, author: .me, content: text, age: "now", boosts: 0, favorites: 0, replies: 0), at: 0)
                }
            }
        }
        .frame(minWidth: 560, minHeight: 640)
    }

    func toggleBoost(_ id: Int) {
        guard let index = posts.firstIndex(where: { $0.id == id }) else { return }
        posts[index].isBoosted.toggle()
        posts[index].boosts += posts[index].isBoosted ? 1 : -1
    }

    func toggleFavorite(_ id: Int) {
        guard let index = posts.firstIndex(where: { $0.id == id }) else { return }
        posts[index].isFavorited.toggle()
        posts[index].favorites += posts[index].isFavorited ? 1 : -1
    }
}
