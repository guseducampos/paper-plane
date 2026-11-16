import SwiftUI

@MainActor func load() async throws {
    let (_, response) = try await URLSession.shared.data(from: URL(string: "https://api.example.com/posts")!)
    let http = response as! HTTPURLResponse
    print(http.statusCode)
}
