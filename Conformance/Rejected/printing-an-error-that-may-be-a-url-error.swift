import SwiftUI

enum LoadError: Error {
    case empty
}

@MainActor
func load() async throws -> Int {
    let (data, _) = try await URLSession.shared.data(from: URL(string: "https://example.com/items")!)
    if data.isEmpty { throw LoadError.empty }
    return data.count
}

do {
    print(try await load())
} catch {
    print("Failed: \(error)")
}
