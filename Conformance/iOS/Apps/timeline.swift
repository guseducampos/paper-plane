import SwiftUI

struct Account: Identifiable, Hashable {
    let id = UUID()
    let displayName: String
    let handle: String
    let tint: Color
}

struct Post: Identifiable, Hashable {
    let id = UUID()
    let author: Account
    var content: String
    let createdAt: Date
    var replies: Int
    var boosts: Int
    var favorites: Int
    var isBoosted = false
    var isFavorited = false
    var isBookmarked = false
}

@MainActor
@Observable
final class TimelineStore {
    var posts: [Post] = []

    init() {
        let ana = Account(displayName: "Ana Ferreira", handle: "@ana@social.example", tint: .orange)
        let ben = Account(displayName: "Ben Okafor", handle: "@ben@fosstodon.example", tint: .blue)
        let chen = Account(displayName: "Chen Wei", handle: "@chen@mastodon.example", tint: .green)
        let now = Date(timeIntervalSince1970: 1_700_000_000)
        posts = [
            Post(author: ana, content: "Shipped a tiny SwiftUI app today. Observation makes state so much nicer.", createdAt: now.addingTimeInterval(-300), replies: 3, boosts: 12, favorites: 48),
            Post(author: ben, content: "Reminder: take a walk, drink some water, and close a few of those browser tabs.", createdAt: now.addingTimeInterval(-3_600), replies: 14, boosts: 30, favorites: 120),
            Post(author: chen, content: "What is your favorite approach to pagination in a timeline? Cursor based feels right to me.", createdAt: now.addingTimeInterval(-7_200), replies: 21, boosts: 4, favorites: 9),
            Post(author: ana, content: "Coffee number three. Compiling.", createdAt: now.addingTimeInterval(-86_400), replies: 0, boosts: 1, favorites: 15),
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

    func toggleBookmark(_ post: Post) {
        guard let index = posts.firstIndex(where: { $0.id == post.id }) else { return }
        posts[index].isBookmarked.toggle()
    }

    func publish(_ text: String) {
        let me = Account(displayName: "You", handle: "@you@social.example", tint: .purple)
        posts.insert(Post(author: me, content: text, createdAt: Date(timeIntervalSince1970: 1_700_000_000), replies: 0, boosts: 0, favorites: 0), at: 0)
    }

    func refresh() async {
        try? await Task.sleep(for: .seconds(1))
        posts.shuffle()
    }
}

struct AvatarView: View {
    let account: Account
    var size: CGFloat = 44

    var body: some View {
        Circle()
            .fill(account.tint.gradient)
            .frame(width: size, height: size)
            .overlay {
                Text(String(account.displayName.prefix(1)))
                    .font(.system(size: size * 0.45, weight: .semibold))
                    .foregroundStyle(.white)
            }
    }
}

struct ActionButton: View {
    let systemImage: String
    let count: Int?
    var isActive = false
    var activeColor: Color = .accentColor
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Image(systemName: systemImage)
                if let count {
                    Text(count, format: .number)
                        .monospacedDigit()
                }
            }
            .foregroundStyle(isActive ? activeColor : .secondary)
        }
        .buttonStyle(.borderless)
    }
}

struct PostRow: View {
    let post: Post
    @Environment(TimelineStore.self) private var store

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            AvatarView(account: post.author)
            VStack(alignment: .leading, spacing: 6) {
                HStack(spacing: 4) {
                    Text(post.author.displayName)
                        .font(.subheadline.bold())
                    Text(post.author.handle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                    Spacer()
                    Text(post.createdAt, format: .dateTime.hour().minute())
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Text(post.content)
                    .font(.body)
                HStack {
                    ActionButton(systemImage: "arrowshape.turn.up.left", count: post.replies) {}
                    Spacer()
                    ActionButton(systemImage: "arrow.2.squarepath", count: post.boosts, isActive: post.isBoosted, activeColor: .green) {
                        store.toggleBoost(post)
                    }
                    Spacer()
                    ActionButton(systemImage: post.isFavorited ? "star.fill" : "star", count: post.favorites, isActive: post.isFavorited, activeColor: .yellow) {
                        store.toggleFavorite(post)
                    }
                    Spacer()
                    ActionButton(systemImage: post.isBookmarked ? "bookmark.fill" : "bookmark", count: nil, isActive: post.isBookmarked) {
                        store.toggleBookmark(post)
                    }
                }
                .font(.subheadline)
                .padding(.top, 4)
            }
        }
        .padding(.vertical, 6)
    }
}

struct ThreadView: View {
    let post: Post

    var body: some View {
        List {
            PostRow(post: post)
            Section("Replies") {
                ForEach(0..<min(post.replies, 3), id: \.self) { index in
                    Label("Reply \(index + 1) to \(post.author.displayName)", systemImage: "text.bubble")
                        .foregroundStyle(.secondary)
                }
            }
        }
        .listStyle(.plain)
        .navigationTitle("Thread")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct ComposeView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(TimelineStore.self) private var store
    @State private var text = ""
    private let limit = 500

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading) {
                TextEditor(text: $text)
                    .scrollContentBackground(.hidden)
                    .padding(8)
                    .background(.quaternary, in: .rect(cornerRadius: 12))
                HStack {
                    Spacer()
                    Text("\(limit - text.count)")
                        .font(.footnote.monospacedDigit())
                        .foregroundStyle(text.count > limit ? .red : .secondary)
                }
            }
            .padding()
            .navigationTitle("New Post")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Post") {
                        store.publish(text)
                        dismiss()
                    }
                    .disabled(text.isEmpty || text.count > limit)
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}

struct ContentView: View {
    @State private var store = TimelineStore()
    @State private var isComposing = false

    var body: some View {
        NavigationStack {
            List(store.posts) { post in
                NavigationLink(value: post) {
                    PostRow(post: post)
                }
            }
            .listStyle(.plain)
            .navigationTitle("Home")
            .navigationDestination(for: Post.self) { post in
                ThreadView(post: post)
            }
            .refreshable {
                await store.refresh()
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        isComposing = true
                    } label: {
                        Image(systemName: "square.and.pencil")
                    }
                }
            }
            .sheet(isPresented: $isComposing) {
                ComposeView()
            }
        }
        .environment(store)
    }
}
