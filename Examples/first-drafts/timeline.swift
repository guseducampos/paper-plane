import SwiftUI

struct Account: Identifiable, Hashable {
    let id: UUID = UUID()
    let displayName: String
    let handle: String
    let tint: Color
}

struct Post: Identifiable {
    let id = UUID()
    let author: Account
    let content: String
    let createdAt: Date
    var boosts: Int
    var favorites: Int
    var replies: Int
    var isBoosted = false
    var isFavorited = false
}

@Observable
final class TimelineModel {
    var posts: [Post]

    init() {
        let ana = Account(displayName: "Ana Ferreira", handle: "@ana@social.example", tint: .orange)
        let ben = Account(displayName: "Ben Okafor", handle: "@ben@fosstodon.example", tint: .blue)
        let chen = Account(displayName: "Chen Wei", handle: "@chen@mastodon.example", tint: .green)
        let now = Date()
        posts = [
            Post(author: ana, content: "Shipped a tiny SwiftUI app today. The new Observable macro makes state so much nicer.", createdAt: now.addingTimeInterval(-300), boosts: 12, favorites: 48, replies: 3),
            Post(author: ben, content: "Reminder: take a walk, drink some water, and close a few of those browser tabs.", createdAt: now.addingTimeInterval(-3600), boosts: 30, favorites: 120, replies: 14),
            Post(author: chen, content: "Does anyone have a favorite approach to pagination in a timeline? Cursor based feels right.", createdAt: now.addingTimeInterval(-7200), boosts: 4, favorites: 9, replies: 21),
            Post(author: ana, content: "Coffee number three. Compiling.", createdAt: now.addingTimeInterval(-86400), boosts: 1, favorites: 15, replies: 0),
        ]
    }

    func toggleBoost(_ post: Post) {
        guard let index = posts.firstIndex(where: { $0.id == post.id }) else { return }
        posts[index].isBoosted.toggle()
        posts[index].boosts += posts[index].isBoosted ? 1 : -1
    }

    func toggleFavorite(_ post: Post) {
        guard let index = posts.firstIndex(where: { $0.id == post.id }) else { return }
        posts[index].isFavorited.toggle()
        posts[index].favorites += posts[index].isFavorited ? 1 : -1
    }

    func publish(_ text: String) {
        let me = Account(displayName: "You", handle: "@you@social.example", tint: .purple)
        posts.insert(Post(author: me, content: text, createdAt: Date(), boosts: 0, favorites: 0, replies: 0), at: 0)
    }
}

struct AvatarView: View {
    let account: Account
    var size: CGFloat = 44

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size / 4)
                .fill(account.tint.gradient)
            Text(String(account.displayName.prefix(1)))
                .font(.system(size: size / 2, weight: .bold))
                .foregroundStyle(.white)
        }
        .frame(width: size, height: size)
    }
}

struct ActionButton: View {
    let systemImage: String
    let count: Int
    let isActive: Bool
    let activeColor: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label("\(count)", systemImage: systemImage)
                .foregroundStyle(isActive ? activeColor : .secondary)
        }
        .buttonStyle(.plain)
    }
}

struct PostRow: View {
    let post: Post
    let model: TimelineModel

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            AvatarView(account: post.author)
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(post.author.displayName).font(.headline)
                    Text(post.author.handle).font(.subheadline).foregroundStyle(.secondary).lineLimit(1)
                    Spacer()
                    Text(post.createdAt, style: .relative).font(.caption).foregroundStyle(.secondary)
                }
                Text(post.content)
                    .font(.body)
                HStack(spacing: 24) {
                    ActionButton(systemImage: "arrowshape.turn.up.left", count: post.replies, isActive: false, activeColor: .blue) {}
                    ActionButton(systemImage: "arrow.2.squarepath", count: post.boosts, isActive: post.isBoosted, activeColor: .green) {
                        model.toggleBoost(post)
                    }
                    ActionButton(systemImage: post.isFavorited ? "star.fill" : "star", count: post.favorites, isActive: post.isFavorited, activeColor: .yellow) {
                        model.toggleFavorite(post)
                    }
                }
                .font(.callout)
            }
        }
        .padding(.vertical, 6)
    }
}

struct PostDetailView: View {
    let post: Post
    let model: TimelineModel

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
                Text(post.createdAt.formatted(date: .abbreviated, time: .shortened))
                    .foregroundStyle(.secondary)
                Divider()
                HStack(spacing: 32) {
                    VStack { Text("\(post.boosts)").font(.headline); Text("Boosts").font(.caption) }
                    VStack { Text("\(post.favorites)").font(.headline); Text("Favorites").font(.caption) }
                    VStack { Text("\(post.replies)").font(.headline); Text("Replies").font(.caption) }
                }
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .navigationTitle("Post")
    }
}

struct ComposeView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var text = ""
    let onPost: (String) -> Void
    private let limit = 500

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading) {
                TextEditor(text: $text)
                    .font(.body)
                    .frame(minHeight: 160)
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(.quaternary))
                HStack {
                    Spacer()
                    Text("\(limit - text.count)")
                        .foregroundStyle(text.count > limit ? .red : .secondary)
                        .monospacedDigit()
                }
            }
            .padding()
            .navigationTitle("New Post")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Post") {
                        onPost(text)
                        dismiss()
                    }
                    .disabled(text.isEmpty || text.count > limit)
                }
            }
        }
        .frame(minWidth: 420, minHeight: 300)
    }
}

struct ContentView: View {
    @State private var model = TimelineModel()
    @State private var isComposing = false

    var body: some View {
        NavigationStack {
            List(model.posts) { post in
                NavigationLink(value: post.id) {
                    PostRow(post: post, model: model)
                }
            }
            .listStyle(.plain)
            .navigationTitle("Home")
            .navigationDestination(for: UUID.self) { id in
                if let post = model.posts.first(where: { $0.id == id }) {
                    PostDetailView(post: post, model: model)
                }
            }
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button("Compose", systemImage: "square.and.pencil") {
                        isComposing = true
                    }
                }
            }
            .sheet(isPresented: $isComposing) {
                ComposeView { text in
                    model.publish(text)
                }
            }
        }
    }
}
