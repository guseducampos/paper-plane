import SwiftUI

struct Article: Identifiable, Hashable {
    let id = UUID()
    let title: String
    let summary: String
    let body: String
    let author: String
    let published: Date
    var isRead = false
    var isStarred = false
}

struct Feed: Identifiable, Hashable {
    let id = UUID()
    let name: String
    let symbol: String
    var articles: [Article]

    var unreadCount: Int { articles.filter { !$0.isRead }.count }
}

enum SidebarItem: Hashable {
    case today
    case unread
    case starred
    case feed(UUID)
}

@Observable
final class Library {
    var feeds: [Feed] = Library.sample

    func articles(for item: SidebarItem?) -> [Article] {
        let all = feeds.flatMap(\.articles).sorted { $0.published > $1.published }
        switch item {
        case .today: return all.filter { Calendar.current.isDateInToday($0.published) }
        case .unread: return all.filter { !$0.isRead }
        case .starred: return all.filter(\.isStarred)
        case .feed(let id): return feeds.first { $0.id == id }?.articles ?? []
        case nil: return []
        }
    }

    func update(_ article: Article, _ change: (inout Article) -> Void) {
        for feedIndex in feeds.indices {
            if let index = feeds[feedIndex].articles.firstIndex(where: { $0.id == article.id }) {
                change(&feeds[feedIndex].articles[index])
            }
        }
    }

    static let sample: [Feed] = {
        let now = Date()
        func article(_ title: String, _ author: String, hoursAgo: Double) -> Article {
            Article(
                title: title,
                summary: "A short look at \(title.lowercased()) and why it matters.",
                body: "This is the full text of “\(title)”. It goes into detail across several paragraphs.\n\nThe second paragraph adds more context, with examples and a few links you cannot follow here.",
                author: author,
                published: now.addingTimeInterval(-hoursAgo * 3600)
            )
        }
        return [
            Feed(name: "Swift Blog", symbol: "swift", articles: [
                article("What's new in Swift 6", "The Swift Team", hoursAgo: 2),
                article("Strict concurrency, explained", "Holly B.", hoursAgo: 30),
            ]),
            Feed(name: "Design Notes", symbol: "paintbrush", articles: [
                article("Typography on small screens", "M. Rivera", hoursAgo: 5),
                article("Color systems that scale", "J. Park", hoursAgo: 50),
                article("Motion with purpose", "M. Rivera", hoursAgo: 80),
            ]),
            Feed(name: "Open Source Weekly", symbol: "chevron.left.forwardslash.chevron.right", articles: [
                article("Maintainer burnout and what helps", "Sam K.", hoursAgo: 1),
            ]),
        ]
    }()
}

struct SidebarView: View {
    let library: Library
    @Binding var selection: SidebarItem?

    var body: some View {
        List(selection: $selection) {
            Section("Smart Feeds") {
                Label("Today", systemImage: "sun.max").tag(SidebarItem.today)
                Label("All Unread", systemImage: "circle.inset.filled").tag(SidebarItem.unread)
                Label("Starred", systemImage: "star.fill").tag(SidebarItem.starred)
            }
            Section("Feeds") {
                ForEach(library.feeds) { feed in
                    HStack {
                        Label(feed.name, systemImage: feed.symbol)
                        Spacer()
                        if feed.unreadCount > 0 {
                            Text("\(feed.unreadCount)")
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                    }
                    .tag(SidebarItem.feed(feed.id))
                }
            }
        }
        .navigationTitle("Feeds")
    }
}

struct ArticleRow: View {
    let article: Article

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Circle()
                .fill(article.isRead ? Color.clear : Color.accentColor)
                .frame(width: 8, height: 8)
                .padding(.top, 6)
            VStack(alignment: .leading, spacing: 3) {
                Text(article.title).font(.headline).lineLimit(2)
                Text(article.summary).font(.subheadline).foregroundStyle(.secondary).lineLimit(2)
                Text(article.published, format: .relative(presentation: .named))
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
            if article.isStarred {
                Image(systemName: "star.fill").foregroundStyle(.yellow).font(.caption)
            }
        }
        .padding(.vertical, 4)
    }
}

struct ArticleView: View {
    let article: Article
    let library: Library

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text(article.title).font(.largeTitle.bold())
                Text("\(article.author) · \(article.published.formatted(date: .long, time: .shortened))")
                    .foregroundStyle(.secondary)
                Divider()
                Text(article.body)
                    .font(.body)
                    .lineSpacing(4)
                    .textSelection(.enabled)
            }
            .padding(24)
            .frame(maxWidth: 680, alignment: .leading)
        }
        .toolbar {
            Button {
                library.update(article) { $0.isStarred.toggle() }
            } label: {
                Image(systemName: article.isStarred ? "star.fill" : "star")
            }
        }
        .onAppear {
            library.update(article) { $0.isRead = true }
        }
    }
}

struct ContentView: View {
    @State private var library = Library()
    @State private var sidebarSelection: SidebarItem? = .unread
    @State private var articleSelection: Article.ID?

    var body: some View {
        NavigationSplitView {
            SidebarView(library: library, selection: $sidebarSelection)
        } content: {
            List(library.articles(for: sidebarSelection), selection: $articleSelection) { article in
                ArticleRow(article: article)
            }
            .navigationTitle("Articles")
        } detail: {
            if let id = articleSelection, let article = library.feeds.flatMap(\.articles).first(where: { $0.id == id }) {
                ArticleView(article: article, library: library)
            } else {
                ContentUnavailableView("No Article Selected", systemImage: "doc.text")
            }
        }
    }
}
