import SwiftUI

@MainActor func load() async throws {
    let (_, response) = try await URLSession.shared.data(from: URL(string: "https://api.example.com/posts")!)
    print(response.statusCode)
}
