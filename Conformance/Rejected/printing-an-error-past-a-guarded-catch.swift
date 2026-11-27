import SwiftUI

struct Item: Decodable {
    let name: String
}

do {
    _ = try JSONDecoder().decode(Item.self, from: Data("{}".utf8))
} catch let failure as DecodingError where failure.localizedDescription.isEmpty {
    print("empty")
} catch {
    print(error)
}
