import SwiftUI

struct Item: Decodable {
    let id: Int
}

func load() -> Item? {
    let item = JSONDecoder().decode(Item.self, from: Data("{}".utf8))
    return item
}

print(load() == nil)
