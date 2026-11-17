import SwiftUI

@MainActor
func load<T: Decodable>(_ json: String) async throws -> T {
    try JSONDecoder().decode(T.self, from: Data(json.utf8))
}

let value = try await load("[1]")
print(value)
