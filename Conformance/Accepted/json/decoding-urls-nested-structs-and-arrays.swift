import SwiftUI

struct Owner: Decodable, Hashable {
    let login: String
    let avatarUrl: URL
}

struct Repository: Identifiable, Decodable, Hashable {
    let id: Int
    let name: String
    let htmlUrl: URL
    let homepage: URL?
    let owner: Owner
}

struct SearchResults: Decodable {
    let totalCount: Int
    let items: [Repository]
}

let json = """
{"total_count": 2, "items": [
  {"id": 1, "name": "engine", "html_url": "https://example.com/a/engine", "homepage": null,
   "owner": {"login": "ada", "avatar_url": "https://example.com/u/1.png"}},
  {"id": 2, "name": "parser", "html_url": "https://example.com/b/parser?tab=readme#top", "homepage": "https://parser.example.com",
   "owner": {"login": "grace", "avatar_url": "https://example.com/u/2.png"}}
]}
"""

let decoder = JSONDecoder()
decoder.keyDecodingStrategy = .convertFromSnakeCase
do {
    let results = try decoder.decode(SearchResults.self, from: Data(json.utf8))
    print(results.totalCount, results.items.count)
    for repo in results.items {
        print(repo.name, repo.htmlUrl.absoluteString, repo.owner.avatarUrl.absoluteString, repo.homepage?.absoluteString ?? "none")
    }
    print(results.items[0] == results.items[0], results.items[0] == results.items[1])
    print(results.items[0].owner.avatarUrl == URL(string: "https://example.com/u/1.png"))
    let unique = Set(results.items.map(\.owner))
    print(unique.count, unique.contains(results.items[1].owner))
    var byURL: [URL: String] = [:]
    for repo in results.items {
        byURL[repo.htmlUrl] = repo.name
    }
    print(byURL[results.items[1].htmlUrl] ?? "missing")
} catch {
    print("failed")
}

let broken = """
{"total_count": 1, "items": [{"id": 3, "name": "x", "html_url": "", "homepage": null, "owner": {"login": "l", "avatar_url": "https://example.com"}}]}
"""
do {
    _ = try decoder.decode(SearchResults.self, from: Data(broken.utf8))
    print("decoded an empty URL")
} catch DecodingError.dataCorrupted {
    print("data corrupted")
} catch {
    print("other error")
}
