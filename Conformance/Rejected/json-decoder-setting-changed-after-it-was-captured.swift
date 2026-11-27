import SwiftUI

struct Item: Decodable {
    let id: Int
}

func load() -> Int {
    let decoder = JSONDecoder()
    let read = { (text: String) -> Int in (try? decoder.decode(Item.self, from: Data(text.utf8)))?.id ?? 0 }
    decoder.keyDecodingStrategy = .convertFromSnakeCase
    return read("{\"id\": 1}")
}

print(load())
