import SwiftUI

struct Author {
    let name: String
    let age: Int?
}

extension Author: Decodable {}

enum Status: String {
    case draft, published
}

extension Status: Codable {}

struct Post {
    let title: String
    let author: Author
    let status: Status
}

extension Post: Decodable {}

let json = """
[{"title": "Hello", "author": {"name": "Ann", "age": 30}, "status": "draft"},
 {"title": "Second", "author": {"name": "Bo"}, "status": "published"}]
"""
do {
    let posts = try JSONDecoder().decode([Post].self, from: Data(json.utf8))
    for post in posts {
        print(post.title, post.author.name, post.author.age ?? -1, post.status)
    }
} catch {
    print("failed")
}
