import SwiftUI

struct Article: Identifiable, Hashable {
    let id = UUID()
    let feedID: UUID
    let title: String
    let summary: String
    let body: String
    let published: Date
    var isRead = false
    var isStarred = false
}

struct Feed: Identifiable, Hashable {
    let id = UUID()
    let name: String
    let systemImage: String
    let color: Color
}

enum SmartFeed: String, CaseIterable, Identifiable {
    case today = "Today"
    case unread = "All Unread"
    case starred = "Starred"

    var id: String { rawValue }

    var systemImage: String {
        switch self {
        case .today: "sun.max.fill"
        case .unread: "circle.inset.filled"
        case .starred: "star.fill"
        }
    }
}

enum Source: Hashable {
    case smart(SmartFeed)
    case feed(Feed)
}

@MainActor
@Observable
final class Library {
    var feeds: [Feed]
    var articles: [Article]

    init() {
        let swift = Feed(name: "Swift Notes", systemImage: "swift", color: .orange)
        let design = Feed(name: "Design Weekly", systemImage: "paintpalette.fill", color: .pink)
        let space = Feed(name: "Orbit Log", systemImage: "globe.americas.fill", color: .blue)
        feeds = [swift, design, space]
        let now = Date(timeIntervalSince1970: 1_700_000_000)
        articles = [
            Article(feedID: swift.id, title: "Value types all the way down", summary: "Why structs make UI state easier to reason about.", body: "Structs are copied on assignment, which means a view can never see a half-updated model. This post walks through three refactors that replaced classes with values.", published: now.addingTimeInterval(-1_800)),
            Article(feedID: swift.id, title: "A gentle tour of result builders", summary: "How the view syntax actually works.", body: "Result builders turn a list of statements into a single value. Here is how buildBlock, buildEither and buildOptional fit together.", published: now.addingTimeInterval(-90_000)),
            Article(feedID: design.id, title: "Grids that breathe", summary: "Spacing systems for dense screens.", body: "A four point grid is a good start, but rhythm matters more than the exact unit. We look at three apps with excellent spacing.", published: now.addingTimeInterval(-3_600), isStarred: true),
            Article(feedID: space.id, title: "Night sky for the week", summary: "Two planets and a meteor shower.", body: "Look east after sunset for the brightest planet. The shower peaks on Thursday before dawn.", published: now.addingTimeInterval(-7_200)),
            Article(feedID: space.id, title: "How orbits decay", summary: "Drag, altitude and a little patience.", body: "Even thin air adds up. Satellites in low orbit lose altitude every day and need regular boosts.", published: now.addingTimeInterval(-200_000), isRead: true),
        ]
    }

    func articles(for source: Source) -> [Article] {
        var filtered: [Article] = []
        switch source {
        case .smart(let smart):
            switch smart {
            case .today:
                filtered = articles.filter { Calendar.current.isDateInToday($0.published) }
            case .unread:
                filtered = articles.filter { !$0.isRead }
            case .starred:
                filtered = articles.filter(\.isStarred)
            }
        case .feed(let feed):
            filtered = articles.filter { $0.feedID == feed.id }
        }
        return filtered.sorted { $0.published > $1.published }
    }

    func unreadCount(for source: Source) -> Int {
        articles(for: source).filter { !$0.isRead }.count
    }

    func feed(for article: Article) -> Feed? {
        feeds.first { $0.id == article.feedID }
    }

    func toggleRead(_ article: Article) {
        guard let index = articles.firstIndex(where: { $0.id == article.id }) else { return }
        articles[index].isRead.toggle()
    }

    func toggleStar(_ article: Article) {
        guard let index = articles.firstIndex(where: { $0.id == article.id }) else { return }
        articles[index].isStarred.toggle()
    }

    func markRead(_ article: Article) {
        guard let index = articles.firstIndex(where: { $0.id == article.id }) else { return }
        articles[index].isRead = true
    }

    func article(withID id: UUID) -> Article? {
        articles.first { $0.id == id }
    }
}

struct ArticleRow: View {
    let article: Article
    let feed: Feed?

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Circle()
                .fill(article.isRead ? Color.clear : Color.accentColor)
                .frame(width: 8, height: 8)
                .padding(.top, 6)
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(feed?.name ?? "")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    if article.isStarred {
                        Image(systemName: "star.fill")
                            .font(.caption)
                            .foregroundStyle(.yellow)
                    }
                    Text(article.published, format: .dateTime.month().day())
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Text(article.title)
                    .font(.headline)
                Text(article.summary)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
        }
    }
}

struct ArticleView: View {
    let articleID: UUID
    @Environment(Library.self) private var library

    var body: some View {
        if let article = library.article(withID: articleID) {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text(library.feed(for: article)?.name ?? "")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Text(article.title)
                        .font(.largeTitle.bold())
                    Text(article.published, style: .date)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    Divider()
                    Text(article.body)
                        .font(.body)
                }
                .padding()
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItemGroup(placement: .bottomBar) {
                    Button {
                        library.toggleRead(article)
                    } label: {
                        Image(systemName: article.isRead ? "circle" : "circle.inset.filled")
                    }
                    Spacer()
                    Button {
                        library.toggleStar(article)
                    } label: {
                        Image(systemName: article.isStarred ? "star.fill" : "star")
                    }
                }
            }
            .onAppear {
                library.markRead(article)
            }
        } else {
            ContentUnavailableView("Article Missing", systemImage: "doc.questionmark")
        }
    }
}

struct ArticleListView: View {
    let source: Source
    let title: String
    @Environment(Library.self) private var library

    var body: some View {
        let articles = library.articles(for: source)
        List(articles) { article in
            NavigationLink(value: article.id) {
                ArticleRow(article: article, feed: library.feed(for: article))
            }
            .swipeActions(edge: .leading) {
                Button {
                    library.toggleRead(article)
                } label: {
                    Label(article.isRead ? "Unread" : "Read", systemImage: "circle.inset.filled")
                }
                .tint(.blue)
            }
            .swipeActions(edge: .trailing) {
                Button {
                    library.toggleStar(article)
                } label: {
                    Label("Star", systemImage: "star")
                }
                .tint(.yellow)
            }
        }
        .listStyle(.plain)
        .overlay {
            if articles.isEmpty {
                ContentUnavailableView("No Articles", systemImage: "tray", description: Text("Nothing to read here."))
            }
        }
        .navigationTitle(title)
        .navigationDestination(for: UUID.self) { id in
            ArticleView(articleID: id)
        }
    }
}

struct ContentView: View {
    @State private var library = Library()

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(SmartFeed.allCases) { smart in
                        NavigationLink(value: Source.smart(smart)) {
                            Label(smart.rawValue, systemImage: smart.systemImage)
                                .badge(library.unreadCount(for: .smart(smart)))
                        }
                    }
                }
                Section("Feeds") {
                    ForEach(library.feeds) { feed in
                        NavigationLink(value: Source.feed(feed)) {
                            Label {
                                Text(feed.name)
                            } icon: {
                                Image(systemName: feed.systemImage)
                                    .foregroundStyle(feed.color)
                            }
                            .badge(library.unreadCount(for: .feed(feed)))
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("Feeds")
            .navigationDestination(for: Source.self) { source in
                switch source {
                case .smart(let smart):
                    ArticleListView(source: source, title: smart.rawValue)
                case .feed(let feed):
                    ArticleListView(source: source, title: feed.name)
                }
            }
        }
        .environment(library)
    }
}
