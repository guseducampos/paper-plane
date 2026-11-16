import SwiftUI

struct FrontPage: Decodable {
    let hits: [Story]
}

struct Story: Decodable, Identifiable, Hashable {
    let objectID: String
    let title: String
    let author: String
    let points: Int?
    let numComments: Int?
    let url: String?

    var id: String { objectID }

    var domain: String {
        guard let url, let host = URL(string: url)?.host else { return "news.ycombinator.com" }
        return host.hasPrefix("www.") ? String(host.dropFirst(4)) : host
    }
}

struct CommentThread: Decodable {
    let children: [Comment]
}

struct Comment: Decodable, Identifiable {
    let id: Int
    let author: String?
    let text: String?
}

let feedBase = "https://hn.algolia.com/api/v1"

@MainActor
func fetchFrontPage() async throws -> [Story] {
    let (data, _) = try await URLSession.shared.data(from: URL(string: feedBase + "/search?tags=front_page&hitsPerPage=20")!)
    let decoder = JSONDecoder()
    decoder.keyDecodingStrategy = .convertFromSnakeCase
    return try decoder.decode(FrontPage.self, from: data).hits
}

@MainActor
func fetchComments(for story: Story) async throws -> [Comment] {
    let (data, _) = try await URLSession.shared.data(from: URL(string: feedBase + "/items/" + story.objectID)!)
    return try JSONDecoder().decode(CommentThread.self, from: data).children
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
                Text(story.domain)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                HStack(spacing: 12) {
                    Label("\(story.points ?? 0)", systemImage: "arrow.up")
                    Label("\(story.numComments ?? 0)", systemImage: "bubble.left")
                    Text("by \(story.author)")
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
    }
}

struct StoryDetailView: View {
    let story: Story
    @State private var comments: [Comment] = []
    @State private var isLoading = true
    @State private var failed = false

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    Text(story.title).font(.title2.bold())
                    Text("\(story.points ?? 0) points by \(story.author)")
                        .foregroundStyle(.secondary)
                    Label(story.domain, systemImage: "globe")
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 6)
            }
            Section("Comments") {
                if isLoading {
                    ProgressView()
                } else if failed {
                    Text("Couldn't load the comments.").foregroundStyle(.secondary)
                } else if comments.isEmpty {
                    Text("No comments yet").foregroundStyle(.secondary)
                } else {
                    ForEach(comments) { comment in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(comment.author ?? "deleted").font(.caption.bold())
                            Text(comment.text ?? "")
                                .font(.callout)
                                .lineLimit(4)
                        }
                        .padding(.vertical, 2)
                    }
                }
            }
        }
        .navigationTitle("Story")
        .task {
            do {
                comments = Array(try await fetchComments(for: story).prefix(10))
            } catch {
                failed = true
            }
            isLoading = false
        }
    }
}

struct ContentView: View {
    @State private var stories: [Story] = []
    @State private var isLoading = true
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            Group {
                if isLoading {
                    ProgressView("Loading top stories…")
                } else if let errorMessage {
                    VStack(spacing: 12) {
                        Image(systemName: "wifi.exclamationmark")
                            .font(.largeTitle)
                            .foregroundStyle(.secondary)
                        Text("Couldn't load stories").font(.headline)
                        Text(errorMessage)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                        Button("Try Again") {
                            Task { await load() }
                        }
                    }
                    .padding()
                } else {
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 0) {
                            HStack {
                                Text("\(stories.count) stories").foregroundStyle(.secondary)
                                Spacer()
                                Button("Reload", systemImage: "arrow.clockwise") {
                                    Task { await load() }
                                }
                            }
                            .padding(.vertical, 8)
                            ForEach(Array(stories.enumerated()), id: \.element.id) { index, story in
                                NavigationLink {
                                    StoryDetailView(story: story)
                                } label: {
                                    StoryRow(rank: index + 1, story: story)
                                }
                                .buttonStyle(.plain)
                                Divider()
                            }
                        }
                        .padding(.horizontal)
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .navigationTitle("Top Stories")
        }
        .task {
            await load()
        }
        .frame(minWidth: 560, minHeight: 640)
    }

    func load() async {
        isLoading = true
        do {
            stories = try await fetchFrontPage()
            errorMessage = nil
        } catch {
            errorMessage = "Check your connection, or allow hn.algolia.com for this program."
        }
        isLoading = false
    }
}
