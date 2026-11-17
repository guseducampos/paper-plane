import SwiftUI

struct Story: Decodable {
    let id: Int
    let title: String
}

struct Comment: Decodable {
    let id: Int
    let text: String?
}

@MainActor
final class Client {
    var requests = 0

    func item<T: Decodable>(_ type: T.Type, json: String) async throws -> T {
        requests += 1
        return try JSONDecoder().decode(T.self, from: Data(json.utf8))
    }

    func list<T: Decodable>(_ json: String) async throws -> [T] {
        requests += 1
        return try JSONDecoder().decode([T].self, from: Data(json.utf8))
    }
}

@MainActor
func load<T: Decodable>(_ json: String) async throws -> T {
    let data = Data(json.utf8)
    let value: T = try JSONDecoder().decode(T.self, from: data)
    return value
}

let client = Client()
do {
    let story = try await client.item(Story.self, json: "{\"id\": 1, \"title\": \"Swift\"}")
    let comment = try await client.item(Comment.self, json: "{\"id\": 2}")
    print(story.title, comment.id, comment.text ?? "none")
    let stories: [Story] = try await client.list("[{\"id\": 3, \"title\": \"A\"}, {\"id\": 4, \"title\": \"B\"}]")
    print(stories.map(\.title), client.requests)
    let loaded: Story = try await load("{\"id\": 5, \"title\": \"Loaded\"}")
    print(loaded.id, loaded.title)
    let numbers: [Int] = try await load("[1, 2, 3]")
    print(numbers.reduce(0, +))
    let broken: Story = try await load("{\"id\": 6}")
    print(broken.title)
} catch {
    print("failed to decode")
}
