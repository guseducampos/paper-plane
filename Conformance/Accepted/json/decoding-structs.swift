import SwiftUI

struct Author: Codable, Hashable {
    let name: String
    let age: Int?
}

enum Status: String, Codable {
    case draft, published
    case archived = "old"
}

enum Priority: Int, Decodable {
    case low = 1, high = 5
}

struct Post: Decodable, Identifiable {
    let id: Int
    let title: String
    let score: Double
    let isPinned: Bool
    let tags: [String]
    let author: Author
    let status: Status
    let priority: Priority
    let counts: [String: Int]
    let note: String?
    let reviewers: [Author]
}

let json = """
[
  {"id": 1, "title": "Hello", "score": 4.5, "isPinned": true, "tags": ["a", "b"],
   "author": {"name": "Ann", "age": 30}, "status": "old", "priority": 5,
   "counts": {"likes": 3}, "note": null, "reviewers": [], "extra": [1, 2, {"x": 1}]},
  {"id": 2, "title": "Second", "score": 3, "isPinned": false, "tags": [],
   "author": {"name": "Bo"}, "status": "draft", "priority": 1,
   "counts": {}, "note": "n", "reviewers": [{"name": "Cy", "age": null}]}
]
"""

do {
    let posts = try JSONDecoder().decode([Post].self, from: Data(json.utf8))
    for post in posts {
        print(post.id, post.title, post.score, post.isPinned, post.tags, post.author.name, post.author.age ?? -1)
        print(post.status.rawValue, post.priority.rawValue, post.counts["likes"] ?? 0, post.counts.count, post.note ?? "none", post.reviewers.map(\.name))
    }
    print(posts[1].reviewers[0].age == nil, posts[0].author == Author(name: "Ann", age: 30))
} catch {
    print("failed")
}
