import SwiftUI

let resultsJSON = """
{"total_count": 4, "items": [{"id": 1, "name": "swift-parser", "full_name": "acme/swift-parser", "description": "A fast incremental parser for Swift source.", "stargazers_count": 18400, "forks_count": 920, "open_issues_count": 41, "language": "Swift", "html_url": "https://code.example.com/acme/swift-parser", "owner": {"login": "acme", "avatar_url": "https://img.example.com/acme.png"}, "updated_at": "2023-11-10T12:00:00Z"}, {"id": 2, "name": "chart-kit", "full_name": "plotworks/chart-kit", "description": "Declarative charts for dashboards.", "stargazers_count": 5300, "forks_count": 310, "open_issues_count": 12, "language": "TypeScript", "html_url": "https://code.example.com/plotworks/chart-kit", "owner": {"login": "plotworks", "avatar_url": "https://img.example.com/plotworks.png"}, "updated_at": "2023-11-10T12:00:00Z"}, {"id": 3, "name": "tiny-vm", "full_name": "bytes/tiny-vm", "description": "A register VM in one file.", "stargazers_count": 870, "forks_count": 44, "open_issues_count": 3, "language": "Rust", "html_url": "https://code.example.com/bytes/tiny-vm", "owner": {"login": "bytes", "avatar_url": "https://img.example.com/bytes.png"}, "updated_at": "2023-11-10T12:00:00Z"}, {"id": 4, "name": "notes", "full_name": "quill/notes", "description": null, "stargazers_count": 120, "forks_count": 9, "open_issues_count": 0, "language": null, "html_url": "https://code.example.com/quill/notes", "owner": {"login": "quill", "avatar_url": "https://img.example.com/quill.png"}, "updated_at": "2023-11-10T12:00:00Z"}]}
"""

struct Owner: Decodable, Hashable {
    let login: String
    let avatarUrl: String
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
    let htmlUrl: String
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
            let data = Data(resultsJSON.utf8)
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
    guard let language else { return .gray }
    switch language {
    case "Swift": return .orange
    case "Rust": return .brown
    case "Go": return .cyan
    case "Python": return .blue
    case "TypeScript", "JavaScript": return .yellow
    default: return .purple
    }
}

struct AvatarView: View {
    let login: String
    var size: CGFloat = 40

    var body: some View {
        Circle()
            .fill(languageColor(login).gradient)
            .frame(width: size, height: size)
            .overlay {
                Text(String(login.prefix(1)).uppercased())
                    .font(.system(size: size * 0.45, weight: .semibold))
                    .foregroundStyle(.white)
            }
    }
}

struct RepositoryRow: View {
    let repo: Repository

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            AvatarView(login: repo.owner.login)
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
        .background(Color.secondary.opacity(0.12), in: .rect(cornerRadius: 12))
    }
}

struct RepositoryDetailView: View {
    let repo: Repository

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack(spacing: 12) {
                    AvatarView(login: repo.owner.login, size: 56)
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
                    Text(repo.updatedAt, format: .dateTime.year().month().day())
                }
                LabeledContent("Web", value: repo.htmlUrl)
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
