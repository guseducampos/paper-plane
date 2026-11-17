import SwiftUI

let storiesJSON = """
{"hits": [{"objectID": "4100", "title": "A tiny interpreter for a subset of Swift", "url": "https://blog.example.com/interpreter", "author": "ada", "points": 412, "num_comments": 88, "created_at_i": 1700000000}, {"objectID": "4101", "title": "Show HN: A weather dashboard in one file", "url": "https://weather.example.org/", "author": "grace", "points": 230, "num_comments": 41, "created_at_i": 1699996400}, {"objectID": "4102", "title": "Why value types make UI code simpler", "url": "https://www.notes.example.net/value-types", "author": "linus", "points": 187, "num_comments": 63, "created_at_i": 1699992800}, {"objectID": "4103", "title": "Ask HN: How do you test layout code?", "url": null, "author": "margaret", "points": 95, "num_comments": 120, "created_at_i": 1699989200}, {"objectID": "4104", "title": "The quiet joy of plain text", "url": "https://writing.example.com/plain-text", "author": "dennis", "points": 64, "num_comments": 12, "created_at_i": 1699985600}]}
"""

let commentsJSON = """
{"id": 4100, "author": "ada", "text": null, "children": [{"id": 1, "author": "grace", "text": "Lovely write-up, thanks.", "children": []}, {"id": 2, "author": "linus", "text": "How fast is the resolver on large files?", "children": []}, {"id": 3, "author": null, "text": null, "children": []}]}
"""

struct Story: Identifiable, Decodable, Hashable {
    let objectID: String
    let title: String
    let url: String?
    let author: String
    let points: Int?
    let numComments: Int?
    let createdAtI: Int

    var id: String { objectID }

    var host: String? {
        guard let url, let host = URL(string: url)?.host() else { return nil }
        return host.replacingOccurrences(of: "www.", with: "")
    }

    var createdAt: Date { Date(timeIntervalSince1970: TimeInterval(createdAtI)) }
}

struct SearchResponse: Decodable {
    let hits: [Story]
}

struct CommentItem: Identifiable, Decodable {
    let id: Int
    let author: String?
    let text: String?
    let children: [CommentItem]
}

enum Feed: String, CaseIterable, Identifiable {
    case front = "front_page"
    case ask = "ask_hn"
    case show = "show_hn"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .front: "Top"
        case .ask: "Ask"
        case .show: "Show"
        }
    }
}

enum LoadState {
    case idle
    case loading
    case loaded([Story])
    case failed(String)
}

@MainActor
@Observable
final class FeedModel {
    var state: LoadState = .idle
    var feed: Feed = .front

    func load() async {
        if case .loaded = state {} else { state = .loading }
        var components = URLComponents(string: "https://hn.algolia.com/api/v1/search")!
        components.queryItems = [
            URLQueryItem(name: "tags", value: feed.rawValue),
            URLQueryItem(name: "hitsPerPage", value: "30"),
        ]
        do {
            let data = Data(storiesJSON.utf8)
            let decoder = JSONDecoder()
            decoder.keyDecodingStrategy = .convertFromSnakeCase
            let response = try decoder.decode(SearchResponse.self, from: data)
            state = .loaded(response.hits)
        } catch {
            state = .failed(error.localizedDescription)
        }
    }
}

struct StoryRow: View {
    let rank: Int
    let story: Story

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text("\(rank)")
                .font(.subheadline.monospacedDigit())
                .foregroundStyle(.orange)
                .frame(width: 24, alignment: .trailing)
            VStack(alignment: .leading, spacing: 4) {
                Text(story.title)
                    .font(.headline)
                    .lineLimit(3)
                if let host = story.host {
                    Text(host)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                HStack(spacing: 12) {
                    Label("\(story.points ?? 0)", systemImage: "arrow.up")
                    Label("\(story.numComments ?? 0)", systemImage: "bubble.left")
                    Text(story.createdAt, format: .dateTime.hour().minute())
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}

struct CommentView: View {
    let comment: CommentItem
    let depth: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(comment.author ?? "deleted")
                .font(.caption.bold())
                .foregroundStyle(.orange)
            Text(comment.text ?? "")
                .font(.callout)
        }
        .padding(.leading, CGFloat(depth) * 12)
    }
}

struct StoryDetailView: View {
    let story: Story
    @State private var comments: [CommentItem] = []
    @State private var isLoading = true

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    Text(story.title)
                        .font(.title3.bold())
                    Text("\(story.points ?? 0) points by \(story.author)")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    if let url = story.url.flatMap(URL.init(string:)) {
                        Link(destination: url) {
                            Label("Open Article", systemImage: "safari")
                        }
                    }
                }
            }
            Section("Comments") {
                if isLoading {
                    ProgressView()
                        .frame(maxWidth: .infinity)
                } else if comments.isEmpty {
                    Text("No comments yet")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(comments) { comment in
                        CommentView(comment: comment, depth: 0)
                    }
                }
            }
        }
        .navigationTitle("\(story.numComments ?? 0) Comments")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await loadComments()
        }
    }

    func loadComments() async {
        defer { isLoading = false }
        guard let url = URL(string: "https://hn.algolia.com/api/v1/items/\(story.objectID)") else { return }
        do {
            let data = Data(commentsJSON.utf8)
            let item = try JSONDecoder().decode(CommentItem.self, from: data)
            comments = item.children
        } catch {
            comments = []
        }
    }
}

struct ContentView: View {
    @State private var model = FeedModel()

    var body: some View {
        NavigationStack {
            Group {
                switch model.state {
                case .idle, .loading:
                    ProgressView("Loading stories")
                case .failed(let message):
                    ContentUnavailableView {
                        Label("Could Not Load", systemImage: "wifi.exclamationmark")
                    } description: {
                        Text(message)
                    } actions: {
                        Button("Try Again") {
                            Task { await model.load() }
                        }
                    }
                case .loaded(let stories):
                    List {
                        ForEach(Array(stories.enumerated()), id: \.element.id) { index, story in
                            NavigationLink(value: story) {
                                StoryRow(rank: index + 1, story: story)
                            }
                        }
                    }
                    .listStyle(.plain)
                    .refreshable {
                        await model.load()
                    }
                }
            }
            .navigationTitle("Hacker News")
            .navigationDestination(for: Story.self) { story in
                StoryDetailView(story: story)
            }
            .toolbar {
                ToolbarItem(placement: .principal) {
                    Picker("Feed", selection: $model.feed) {
                        ForEach(Feed.allCases) { feed in
                            Text(feed.title).tag(feed)
                        }
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 220)
                }
            }
            .task(id: model.feed) {
                await model.load()
            }
        }
    }
}
