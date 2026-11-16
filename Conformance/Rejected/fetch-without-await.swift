import SwiftUI

@MainActor func load() async throws {
    let (data, _) = try URLSession.shared.data(from: URL(string: "https://api.example.com/posts")!)
    print(data.count)
}
