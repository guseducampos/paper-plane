import SwiftUI

struct SearchResponse: Decodable {
    let totalCount: Int
    let items: [Repository]
}

struct Owner: Decodable, Hashable {
    let login: String
}

struct Repository: Decodable, Identifiable, Hashable {
    let id: Int
    let name: String
    let fullName: String
    let description: String?
    let stargazersCount: Int
    let forksCount: Int
    let openIssuesCount: Int
    let language: String?
    let owner: Owner
}

enum SearchError: Error {
    case badStatus(Int)
}

let searchJSON = """
{"total_count": 4182, "items": [{"id": 1, "name": "swift-dynamic", "full_name": "lena/swift-dynamic", "description": "Run SwiftUI source without compiling it.", "stargazers_count": 12400, "forks_count": 310, "open_issues_count": 42, "language": "Swift", "owner": {"login": "lena"}}, {"id": 2, "name": "calm-reader", "full_name": "omar/calm-reader", "description": "A quiet feed reader for the desktop.", "stargazers_count": 2890, "forks_count": 120, "open_issues_count": 7, "language": "Swift", "owner": {"login": "omar"}}, {"id": 3, "name": "charts-kit", "full_name": "kim/charts-kit", "description": null, "stargazers_count": 980, "forks_count": 45, "open_issues_count": 3, "language": "TypeScript", "owner": {"login": "kim"}}, {"id": 4, "name": "tiny-http", "full_name": "ada/tiny-http", "description": "An HTTP server in one file.", "stargazers_count": 56, "forks_count": 4, "open_issues_count": 0, "language": "Rust", "owner": {"login": "ada"}}]}
"""

@MainActor
func searchRepositories(_ query: String) async throws -> SearchResponse {
    guard !query.contains(" ") else { throw SearchError.badStatus(422) }
    let decoder = JSONDecoder()
    decoder.keyDecodingStrategy = .convertFromSnakeCase
    return try decoder.decode(SearchResponse.self, from: Data(searchJSON.utf8))
}

func languageColor(_ language: String?) -> Color {
    guard let language else { return .gray }
    switch language {
    case "Swift": return .orange
    case "Python": return .blue
    case "JavaScript", "TypeScript": return .yellow
    case "Rust": return .brown
    case "Go": return .cyan
    default: return .gray
    }
}

struct RepositoryRow: View {
    let repository: Repository

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Circle()
                    .fill(languageColor(repository.language).gradient)
                    .frame(width: 20, height: 20)
                    .overlay {
                        Text(String(repository.owner.login.prefix(1)).uppercased())
                            .font(.caption2.bold())
                            .foregroundStyle(.white)
                    }
                Text(repository.fullName).font(.headline)
            }
            if let description = repository.description {
                Text(description).font(.subheadline).foregroundStyle(.secondary).lineLimit(2)
            }
            HStack(spacing: 14) {
                if let language = repository.language {
                    Label(language, systemImage: "circle.fill")
                        .foregroundStyle(languageColor(language))
                }
                Label(repository.stargazersCount.formatted(.number.notation(.compactName)), systemImage: "star")
                Label("\(repository.forksCount)", systemImage: "tuningfork")
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
    }
}

struct StatTile: View {
    let title: String
    let value: Int
    let systemImage: String

    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: systemImage).font(.title2).foregroundStyle(.tint)
            Text(value.formatted(.number)).font(.title3.bold())
            Text(title).font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(Color.secondary.opacity(0.1), in: RoundedRectangle(cornerRadius: 10))
    }
}

struct RepositoryDetail: View {
    let repository: Repository

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text(repository.name).font(.largeTitle.bold())
                Text("by \(repository.owner.login)").foregroundStyle(.secondary)
                if let description = repository.description {
                    Text(description).font(.title3)
                }
                HStack(spacing: 12) {
                    StatTile(title: "Stars", value: repository.stargazersCount, systemImage: "star.fill")
                    StatTile(title: "Forks", value: repository.forksCount, systemImage: "tuningfork")
                    StatTile(title: "Issues", value: repository.openIssuesCount, systemImage: "exclamationmark.circle")
                }
                LabeledContent("Language", value: repository.language ?? "Unknown")
                LabeledContent("Repository", value: "github.com/\(repository.fullName)")
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .navigationTitle(repository.fullName)
    }
}

struct ContentView: View {
    @State private var query = "swiftui"
    @State private var results: [Repository] = []
    @State private var totalCount = 0
    @State private var isSearching = false
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                HStack {
                    TextField("Search GitHub", text: $query)
                        .textFieldStyle(.roundedBorder)
                        .onSubmit { Task { await search() } }
                    Button("Search", systemImage: "magnifyingglass") {
                        Task { await search() }
                    }
                }
                .padding()
                if isSearching {
                    ProgressView().frame(maxHeight: .infinity)
                } else if let errorMessage {
                    VStack(spacing: 8) {
                        Image(systemName: "exclamationmark.triangle").font(.largeTitle).foregroundStyle(.secondary)
                        Text("Search Failed").font(.headline)
                        Text(errorMessage).foregroundStyle(.secondary).multilineTextAlignment(.center)
                    }
                    .padding()
                    .frame(maxHeight: .infinity)
                } else {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("\(totalCount.formatted(.number)) repositories")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            ForEach(results) { repository in
                                NavigationLink {
                                    RepositoryDetail(repository: repository)
                                } label: {
                                    RepositoryRow(repository: repository)
                                }
                                .buttonStyle(.plain)
                                Divider()
                            }
                        }
                        .padding(.horizontal)
                    }
                }
            }
            .navigationTitle("Repositories")
        }
        .task { await search() }
        .frame(minWidth: 560, minHeight: 640)
    }

    func search() async {
        guard !query.isEmpty else { return }
        isSearching = true
        do {
            let response = try await searchRepositories(query)
            results = response.items
            totalCount = response.totalCount
            errorMessage = nil
        } catch {
            results = []
            errorMessage = "Check your connection, or allow api.github.com for this program."
        }
        isSearching = false
    }
}
