import SwiftUI

struct Item: Decodable {
    let id: Int
}

do {
    _ = try JSONDecoder().decode(Item.self, from: Data("{}".utf8))
} catch {
    print(error)
}
