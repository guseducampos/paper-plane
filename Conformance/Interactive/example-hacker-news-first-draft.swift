import SwiftUI

struct Story: Identifiable, Decodable {
    let id: Int
    let title: String
    let by: String
    let score: Int
    let time: Int
    let descendants: Int?
    let url: String?
    let kids: [Int]?

    var domain: String? {
        guard let url, let host = URL(string: url)?.host() else { return nil }
        return host.replacingOccurrences(of: "www.", with: "")
    }
}

struct Comment: Identifiable, Decodable {
    let id: Int
    let by: String?
    let text: String?
    let time: Int
}

enum LoadState<Value> {
    case idle
    case loading
    case loaded(Value)
    case failed(Error)
}

let itemsJSON: [Int: String] = [
    101: """
    {"id": 101, "title": "A tiny interpreter for SwiftUI", "by": "lena", "score": 412, "time": 1700000000, "descendants": 2, "url": "https://www.example.com/interpreter", "kids": [1, 2]}
    """,
    102: """
    {"id": 102, "title": "Show HN: A calm RSS reader", "by": "omar", "score": 288, "time": 1700000100, "descendants": 0, "url": "https://reader.example.org/"}
    """,
    103: """
    {"id": 103, "title": "Why value types make state easier", "by": "kim", "score": 151, "time": 1700000200}
    """,
    1: """
    {"id": 1, "by": "max", "text": "This is a neat idea.", "time": 1700000300}
    """,
    2: """
    {"id": 2, "text": "Every program also compiles with swiftc.", "time": 1700000400}
    """,
]

let topStoriesJSON = "[101, 102, 103, 104]"

@MainActor
@Observable
final class HackerNewsClient {
    var stories: LoadState<[Story]> = .idle

    func loadTopStories() async {
        stories = .loading
        do {
            let data = Data(topStoriesJSON.utf8)
            let ids = try JSONDecoder().decode([Int].self, from: data)
            var loaded: [Story] = []
            for id in ids.prefix(20) {
                if let story = try? await item(Story.self, id: id) {
                    loaded.append(story)
                }
            }
            stories = .loaded(loaded)
        } catch {
            stories = .failed(error)
        }
    }

    func item<T: Decodable>(_ type: T.Type, id: Int) async throws -> T {
        let data = Data((itemsJSON[id] ?? "{}").utf8)
        return try JSONDecoder().decode(T.self, from: data)
    }
}

struct StoryRow: View {
    let rank: Int
    let story: Story

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text("\(rank)")
                .font(.headline.monospacedDigit())
                .foregroundStyle(.orange)
                .frame(width: 28, alignment: .trailing)
            VStack(alignment: .leading, spacing: 4) {
                Text(story.title)
                    .font(.headline)
                if let domain = story.domain {
                    Text(domain).font(.caption).foregroundStyle(.secondary)
                }
                HStack(spacing: 12) {
                    Label("\(story.score)", systemImage: "arrow.up")
                    Label("\(story.descendants ?? 0)", systemImage: "bubble.left")
                    Text("by \(story.by)")
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}

struct StoryDetailView: View {
    let story: Story
    let client: HackerNewsClient
    @State private var comments: [Comment] = []
    @State private var isLoading = true

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    Text(story.title).font(.title2.bold())
                    Text("\(story.score) points by \(story.by)")
                        .foregroundStyle(.secondary)
                    if let url = story.url, let link = URL(string: url) {
                        Link(destination: link) {
                            Label(story.domain ?? url, systemImage: "safari")
                        }
                    }
                }
                .padding(.vertical, 6)
            }
            Section("Comments") {
                if isLoading {
                    ProgressView()
                } else if comments.isEmpty {
                    Text("No comments yet").foregroundStyle(.secondary)
                } else {
                    ForEach(comments) { comment in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(comment.by ?? "deleted").font(.caption.bold())
                            Text(comment.text ?? "")
                                .font(.callout)
                        }
                        .padding(.vertical, 2)
                    }
                }
            }
        }
        .navigationTitle("Story")
        .task {
            for id in (story.kids ?? []).prefix(10) {
                if let comment = try? await client.item(Comment.self, id: id) {
                    comments.append(comment)
                }
            }
            isLoading = false
        }
    }
}

struct DraftContentView: View {
    @State private var client = HackerNewsClient()

    var body: some View {
        NavigationStack {
            Group {
                switch client.stories {
                case .idle, .loading:
                    ProgressView("Loading top stories…")
                case .failed(let error):
                    ContentUnavailableView {
                        Label("Couldn't load stories", systemImage: "wifi.exclamationmark")
                    } description: {
                        Text(error.localizedDescription)
                    } actions: {
                        Button("Try Again") {
                            Task { await client.loadTopStories() }
                        }
                    }
                case .loaded(let stories):
                    List {
                        ForEach(Array(stories.enumerated()), id: \.element.id) { index, story in
                            NavigationLink {
                                StoryDetailView(story: story, client: client)
                            } label: {
                                StoryRow(rank: index + 1, story: story)
                            }
                        }
                    }
                    .refreshable {
                        await client.loadTopStories()
                    }
                }
            }
            .navigationTitle("Top Stories")
            .toolbar {
                Button {
                    Task { await client.loadTopStories() }
                } label: {
                    Image(systemName: "arrow.clockwise")
                }
            }
        }
        .task {
            await client.loadTopStories()
        }
    }
}

struct ContentView: View {
    @State private var showsDetail = false

    private var firstStory: Story? {
        try? JSONDecoder().decode(Story.self, from: Data((itemsJSON[101] ?? "{}").utf8))
    }

    var body: some View {
        VStack(spacing: 0) {
            Button(showsDetail ? "Show list" : "Show first story") {
                showsDetail.toggle()
            }
            .padding(8)
            if showsDetail, let story = firstStory {
                NavigationStack {
                    StoryDetailView(story: story, client: HackerNewsClient())
                }
            } else {
                DraftContentView()
            }
        }
        .frame(width: 560, height: 460)
    }
}
