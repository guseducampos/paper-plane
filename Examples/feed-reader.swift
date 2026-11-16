import SwiftUI

struct Article: Identifiable, Hashable {
    let id: Int
    let feedID: Int
    let title: String
    let author: String
    let published: String
    var isRead = false
    var isStarred = false

    var summary: String { "A short look at \(title.lowercased()) and why it matters." }

    var body: String {
        "This is the full text of “\(title)”. It goes into detail across several paragraphs.\n\nThe second paragraph adds context, with examples and a few links you cannot follow here.\n\nThe last paragraph sums it up."
    }
}

struct Feed: Identifiable, Hashable {
    let id: Int
    let name: String
    let symbol: String
}

enum SidebarItem: Hashable {
    case unread
    case starred
    case feed(Int)
}

struct Library {
    var feeds: [Feed] = [
        Feed(id: 1, name: "Swift Blog", symbol: "swift"),
        Feed(id: 2, name: "Design Notes", symbol: "paintbrush"),
        Feed(id: 3, name: "Open Source Weekly", symbol: "chevron.left.forwardslash.chevron.right"),
    ]

    var articles: [Article] = [
        Article(id: 1, feedID: 3, title: "Maintainer burnout and what helps", author: "Sam K.", published: "1 hour ago"),
        Article(id: 2, feedID: 1, title: "What's new in Swift 6", author: "The Swift Team", published: "2 hours ago"),
        Article(id: 3, feedID: 2, title: "Typography on small screens", author: "M. Rivera", published: "5 hours ago", isStarred: true),
        Article(id: 4, feedID: 1, title: "Strict concurrency, explained", author: "Holly B.", published: "Yesterday", isRead: true),
        Article(id: 5, feedID: 2, title: "Color systems that scale", author: "J. Park", published: "2 days ago"),
        Article(id: 6, feedID: 2, title: "Motion with purpose", author: "M. Rivera", published: "3 days ago", isRead: true),
    ]

    func articles(for item: SidebarItem?) -> [Article] {
        guard let item else { return [] }
        switch item {
        case .unread: return articles.filter { !$0.isRead }
        case .starred: return articles.filter(\.isStarred)
        case .feed(let id): return articles.filter { $0.feedID == id }
        }
    }

    func unreadCount(of feed: Feed) -> Int {
        articles.filter { $0.feedID == feed.id && !$0.isRead }.count
    }

    func feedName(of article: Article) -> String {
        feeds.first { $0.id == article.feedID }?.name ?? ""
    }
}

struct SidebarRow: View {
    let title: String
    let symbol: String
    let count: Int

    var body: some View {
        HStack {
            Label(title, systemImage: symbol)
            Spacer()
            if count > 0 {
                Text("\(count)")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
        }
    }
}

struct ArticleRow: View {
    let article: Article
    let feedName: String

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Circle()
                .fill(article.isRead ? Color.clear : Color.accentColor)
                .frame(width: 8, height: 8)
                .padding(.top, 6)
            VStack(alignment: .leading, spacing: 3) {
                Text(article.title).font(.headline).lineLimit(2)
                Text(article.summary).font(.subheadline).foregroundStyle(.secondary).lineLimit(2)
                Text("\(feedName) · \(article.published)")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
            Spacer()
            if article.isStarred {
                Image(systemName: "star.fill").foregroundStyle(.yellow).font(.caption)
            }
        }
        .padding(.vertical, 4)
    }
}

struct ArticleView: View {
    let article: Article
    let feedName: String
    let onToggleStar: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text(feedName.uppercased())
                    .font(.caption.bold())
                    .foregroundStyle(.secondary)
                Text(article.title).font(.largeTitle.bold())
                Text("\(article.author) · \(article.published)")
                    .foregroundStyle(.secondary)
                Button(article.isStarred ? "Unstar" : "Star", systemImage: article.isStarred ? "star.fill" : "star", action: onToggleStar)
                Divider()
                Text(article.body)
                    .lineSpacing(4)
            }
            .padding(24)
            .frame(maxWidth: 680, alignment: .leading)
        }
    }
}

struct ContentView: View {
    @State private var library = Library()
    @State private var sidebarSelection: SidebarItem? = .unread
    @State private var articleSelection: Int?

    var selectedArticle: Article? {
        library.articles.first { $0.id == articleSelection }
    }

    var body: some View {
        NavigationSplitView {
            List(selection: $sidebarSelection) {
                Section("Smart Feeds") {
                    SidebarRow(title: "All Unread", symbol: "circle.inset.filled", count: library.articles(for: .unread).count)
                        .tag(SidebarItem.unread)
                    SidebarRow(title: "Starred", symbol: "star.fill", count: 0)
                        .tag(SidebarItem.starred)
                }
                Section("Feeds") {
                    ForEach(library.feeds) { feed in
                        SidebarRow(title: feed.name, symbol: feed.symbol, count: library.unreadCount(of: feed))
                            .tag(SidebarItem.feed(feed.id))
                    }
                }
            }
        } content: {
            List(library.articles(for: sidebarSelection), selection: $articleSelection) { article in
                ArticleRow(article: article, feedName: library.feedName(of: article))
                    .tag(article.id)
            }
        } detail: {
            if let article = selectedArticle {
                ArticleView(article: article, feedName: library.feedName(of: article)) {
                    toggleStar(article.id)
                }
            } else {
                VStack(spacing: 8) {
                    Image(systemName: "doc.text").font(.largeTitle).foregroundStyle(.secondary)
                    Text("No Article Selected").font(.title3).foregroundStyle(.secondary)
                }
            }
        }
        .onChange(of: articleSelection) {
            if let index = library.articles.firstIndex(where: { $0.id == articleSelection }) {
                library.articles[index].isRead = true
            }
        }
        .frame(minWidth: 900, minHeight: 560)
    }

    func toggleStar(_ id: Int) {
        if let index = library.articles.firstIndex(where: { $0.id == id }) {
            library.articles[index].isStarred.toggle()
        }
    }
}
