import SwiftUI

struct Item: Decodable {
    let id: Int
}

do {
    _ = try JSONDecoder().decode(Item.self, from: Data("{}".utf8))
} catch DecodingError.keyNotFound(let key, _) {
    print(key.stringValue)
} catch {
    print("other")
}
