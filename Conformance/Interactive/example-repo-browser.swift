import SwiftUI

let resultsJSON = """
{"total_count": 4, "items": [{"id": 1, "name": "swift-parser", "full_name": "acme/swift-parser", "description": "A fast incremental parser for Swift source.", "stargazers_count": 18400, "forks_count": 920, "open_issues_count": 41, "language": "Swift", "html_url": "https://code.example.com/acme/swift-parser", "owner": {"login": "acme", "avatar_url": "https://img.example.com/acme.png"}, "updated_at": "2023-11-10T12:00:00Z"}, {"id": 2, "name": "chart-kit", "full_name": "plotworks/chart-kit", "description": "Declarative charts for dashboards.", "stargazers_count": 5300, "forks_count": 310, "open_issues_count": 12, "language": "TypeScript", "html_url": "https://code.example.com/plotworks/chart-kit", "owner": {"login": "plotworks", "avatar_url": "https://img.example.com/plotworks.png"}, "updated_at": "2023-11-10T12:00:00Z"}, {"id": 3, "name": "tiny-vm", "full_name": "bytes/tiny-vm", "description": "A register VM in one file.", "stargazers_count": 870, "forks_count": 44, "open_issues_count": 3, "language": "Rust", "html_url": "https://code.example.com/bytes/tiny-vm", "owner": {"login": "bytes", "avatar_url": "https://img.example.com/bytes.png"}, "updated_at": "2023-11-10T12:00:00Z"}, {"id": 4, "name": "notes", "full_name": "quill/notes", "description": null, "stargazers_count": 120, "forks_count": 9, "open_issues_count": 0, "language": null, "html_url": "https://code.example.com/quill/notes", "owner": {"login": "quill", "avatar_url": "https://img.example.com/quill.png"}, "updated_at": "2023-11-10T12:00:00Z"}]}
"""

struct SearchResponse: Decodable {
    let totalCount: Int
    let items: [Repository]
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
    let htmlUrl: String
    let owner: Owner
    let updatedAt: Date

    struct Owner: Decodable, Hashable {
        let login: String
        let avatarUrl: String
    }
}

enum SearchError: LocalizedError {
    case badStatus(Int)

    var errorDescription: String? {
        switch self {
        case .badStatus(let code): "GitHub returned status \(code)."
        }
    }
}

@MainActor
@Observable
final class RepositorySearch {
    var query = "swiftui"
    var results: [Repository] = []
    var totalCount = 0
    var isSearching = false
    var errorMessage: String?

    func search() async {
        guard !query.isEmpty else { return }
        isSearching = true
        errorMessage = nil
        defer { isSearching = false }
        do {
            let data = Data(resultsJSON.utf8)
            let decoder = JSONDecoder()
            decoder.keyDecodingStrategy = .convertFromSnakeCase
            decoder.dateDecodingStrategy = .iso8601
            let decoded = try decoder.decode(SearchResponse.self, from: data)
            results = decoded.items
            totalCount = decoded.totalCount
        } catch {
            errorMessage = error.localizedDescription
            results = []
        }
    }
}

struct LanguageDot: View {
    let language: String?

    var color: Color {
        switch language {
        case "Swift": .orange
        case "Python": .blue
        case "JavaScript", "TypeScript": .yellow
        case "Rust": .brown
        case "Go": .cyan
        default: .gray
        }
    }

    var body: some View {
        if let language {
            HStack(spacing: 4) {
                Circle().fill(color).frame(width: 10, height: 10)
                Text(language)
            }
        }
    }
}

struct RepositoryRow: View {
    let repository: Repository

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                AsyncImage(url: URL(string: repository.owner.avatarUrl)) { image in
                    image.resizable()
                } placeholder: {
                    Color.gray.opacity(0.3)
                }
                .frame(width: 20, height: 20)
                .clipShape(Circle())
                Text(repository.fullName).font(.headline)
            }
            if let description = repository.description {
                Text(description).font(.subheadline).foregroundStyle(.secondary).lineLimit(2)
            }
            HStack(spacing: 14) {
                LanguageDot(language: repository.language)
                Label(repository.stargazersCount.formatted(.number.notation(.compactName)), systemImage: "star")
                Label("\(repository.forksCount)", systemImage: "tuningfork")
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        .padding(.vertical, 4)
    }
}

struct StatTile: View {
    let title: String
    let value: Int
    let systemImage: String

    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: systemImage).font(.title2).foregroundStyle(.tint)
            Text(value, format: .number).font(.title3.bold())
            Text(title).font(.caption).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 10))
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
                LabeledContent("Updated", value: repository.updatedAt.formatted(date: .abbreviated, time: .omitted))
                if let url = URL(string: repository.htmlUrl) {
                    Link("Open on GitHub", destination: url)
                }
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .navigationTitle(repository.fullName)
    }
}

struct DraftView: View {
    @State private var search = RepositorySearch()

    var body: some View {
        NavigationStack {
            List(search.results) { repository in
                NavigationLink(value: repository) {
                    RepositoryRow(repository: repository)
                }
            }
            .overlay {
                if search.isSearching {
                    ProgressView()
                } else if let message = search.errorMessage {
                    ContentUnavailableView("Search Failed", systemImage: "exclamationmark.triangle", description: Text(message))
                } else if search.results.isEmpty {
                    ContentUnavailableView.search(text: search.query)
                }
            }
            .navigationTitle("Repositories")
            .navigationSubtitle("\(search.totalCount) results")
            .navigationDestination(for: Repository.self) { RepositoryDetail(repository: $0) }
            .searchable(text: $search.query, prompt: "Search GitHub")
        }
        .task { await search.search() }
    }
}

struct ContentView: View {
    var body: some View {
        DraftView()
            .frame(minWidth: 560, minHeight: 640)
    }
}
