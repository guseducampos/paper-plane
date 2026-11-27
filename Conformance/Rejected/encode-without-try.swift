import SwiftUI

struct Item: Encodable {
    let id: Int
}

func size() -> Int {
    let data = JSONEncoder().encode(Item(id: 1))
    return data.count
}

print(size())
