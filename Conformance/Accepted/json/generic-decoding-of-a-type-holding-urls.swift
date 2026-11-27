import SwiftUI

struct Link: Codable {
    let title: String
    let url: URL
    let mirrors: [URL]
}

func fetch<T: Decodable>(_ type: T.Type, from text: String) throws -> T {
    try JSONDecoder().decode(T.self, from: Data(text.utf8))
}

func roundTrip<T: Codable>(_ value: T) throws -> T {
    try JSONDecoder().decode(T.self, from: JSONEncoder().encode(value))
}

do {
    let link = try fetch(Link.self, from: "{\"title\": \"a\", \"url\": \"https://example.com/a\", \"mirrors\": [\"https://m.example.com/a\"]}")
    print(link.title, link.url.absoluteString, link.mirrors.map(\.absoluteString))
    let url = try fetch(URL.self, from: "\"https://example.com/b\"")
    print(url.absoluteString)
    print(try roundTrip(link).mirrors.count)
} catch {
    print("failed")
}
