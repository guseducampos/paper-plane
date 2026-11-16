import SwiftUI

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
        var components = URLComponents(string: "https://api.github.com/search/repositories")!
        components.queryItems = [URLQueryItem(name: "q", value: query), URLQueryItem(name: "per_page", value: "25")]
        var request = URLRequest(url: components.url!)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            if let http = response as? HTTPURLResponse, http.statusCode != 200 {
                throw SearchError.badStatus(http.statusCode)
            }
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

struct ContentView: View {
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
            .onSubmit(of: .search) {
                Task { await search.search() }
            }
        }
        .task { await search.search() }
    }
}
