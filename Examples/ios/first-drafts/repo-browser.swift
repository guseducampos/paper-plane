import SwiftUI

struct Owner: Decodable, Hashable {
    let login: String
    let avatarUrl: URL
}

struct Repository: Identifiable, Decodable, Hashable {
    let id: Int
    let name: String
    let fullName: String
    let description: String?
    let stargazersCount: Int
    let forksCount: Int
    let openIssuesCount: Int
    let language: String?
    let htmlUrl: URL
    let owner: Owner
    let updatedAt: Date
}

struct SearchResults: Decodable {
    let totalCount: Int
    let items: [Repository]
}

enum SortOrder: String, CaseIterable, Identifiable {
    case stars, forks, updated
    var id: String { rawValue }
    var title: String { rawValue.capitalized }
}

@MainActor
@Observable
final class SearchModel {
    var query = ""
    var sort: SortOrder = .stars
    var results: [Repository] = []
    var totalCount = 0
    var isSearching = false
    var errorMessage: String?

    func search() async {
        let trimmed = query.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else {
            results = []
            return
        }
        isSearching = true
        defer { isSearching = false }
        var components = URLComponents(string: "https://api.github.com/search/repositories")!
        components.queryItems = [
            URLQueryItem(name: "q", value: trimmed),
            URLQueryItem(name: "sort", value: sort.rawValue),
            URLQueryItem(name: "per_page", value: "25"),
        ]
        var request = URLRequest(url: components.url!)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        do {
            let (data, _) = try await URLSession.shared.data(for: request)
            let decoder = JSONDecoder()
            decoder.keyDecodingStrategy = .convertFromSnakeCase
            decoder.dateDecodingStrategy = .iso8601
            let decoded = try decoder.decode(SearchResults.self, from: data)
            results = decoded.items
            totalCount = decoded.totalCount
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

func languageColor(_ language: String?) -> Color {
    switch language {
    case "Swift": .orange
    case "Rust": .brown
    case "Go": .cyan
    case "Python": .blue
    case "TypeScript", "JavaScript": .yellow
    case nil: .gray
    default: .purple
    }
}

struct AvatarView: View {
    let url: URL
    var size: CGFloat = 40

    var body: some View {
        AsyncImage(url: url) { image in
            image.resizable().scaledToFill()
        } placeholder: {
            Circle().fill(.quaternary)
        }
        .frame(width: size, height: size)
        .clipShape(Circle())
    }
}

struct RepositoryRow: View {
    let repo: Repository

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            AvatarView(url: repo.owner.avatarUrl)
            VStack(alignment: .leading, spacing: 4) {
                Text(repo.fullName)
                    .font(.headline)
                if let description = repo.description {
                    Text(description)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
                HStack(spacing: 12) {
                    Label(repo.stargazersCount.formatted(.number.notation(.compactName)), systemImage: "star")
                    if let language = repo.language {
                        HStack(spacing: 4) {
                            Circle().fill(languageColor(language)).frame(width: 8, height: 8)
                            Text(language)
                        }
                    }
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }
        }
    }
}

struct StatTile: View {
    let title: String
    let value: Int
    let systemImage: String

    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: systemImage)
                .font(.title2)
                .foregroundStyle(.tint)
            Text(value, format: .number.notation(.compactName))
                .font(.title3.bold())
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(.quaternary.opacity(0.5), in: .rect(cornerRadius: 12))
    }
}

struct RepositoryDetailView: View {
    let repo: Repository

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 12) {
                    AvatarView(url: repo.owner.avatarUrl, size: 56)
                    VStack(alignment: .leading) {
                        Text(repo.owner.login)
                            .foregroundStyle(.secondary)
                        Text(repo.name)
                            .font(.title2.bold())
                    }
                }
                if let description = repo.description {
                    Text(description)
                        .font(.body)
                }
                HStack(spacing: 12) {
                    StatTile(title: "Stars", value: repo.stargazersCount, systemImage: "star.fill")
                    StatTile(title: "Forks", value: repo.forksCount, systemImage: "tuningfork")
                    StatTile(title: "Issues", value: repo.openIssuesCount, systemImage: "exclamationmark.circle")
                }
                LabeledContent("Language", value: repo.language ?? "Unknown")
                LabeledContent("Updated") {
                    Text(repo.updatedAt, format: .relative(presentation: .named))
                }
                Link(destination: repo.htmlUrl) {
                    Label("View on the Web", systemImage: "safari")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
            }
            .padding()
        }
        .navigationTitle(repo.name)
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct ContentView: View {
    @State private var model = SearchModel()

    var body: some View {
        NavigationStack {
            List(model.results) { repo in
                NavigationLink(value: repo) {
                    RepositoryRow(repo: repo)
                }
            }
            .listStyle(.plain)
            .overlay {
                if model.isSearching {
                    ProgressView()
                } else if let message = model.errorMessage {
                    ContentUnavailableView("Search Failed", systemImage: "exclamationmark.triangle", description: Text(message))
                } else if model.results.isEmpty && !model.query.isEmpty {
                    ContentUnavailableView.search(text: model.query)
                } else if model.results.isEmpty {
                    ContentUnavailableView("Search Repositories", systemImage: "magnifyingglass", description: Text("Find projects by name or topic."))
                }
            }
            .navigationTitle("Repositories")
            .navigationDestination(for: Repository.self) { repo in
                RepositoryDetailView(repo: repo)
            }
            .searchable(text: $model.query, prompt: "swift, charts, parser…")
            .onSubmit(of: .search) {
                Task { await model.search() }
            }
            .toolbar {
                Menu {
                    Picker("Sort", selection: $model.sort) {
                        ForEach(SortOrder.allCases) { order in
                            Text(order.title).tag(order)
                        }
                    }
                } label: {
                    Label("Sort", systemImage: "arrow.up.arrow.down")
                }
            }
            .onChange(of: model.sort) {
                Task { await model.search() }
            }
        }
    }
}
