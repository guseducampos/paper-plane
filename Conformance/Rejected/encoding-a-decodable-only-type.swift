import SwiftUI

struct Item: Decodable {
    let id: Int
}

let data = try? JSONEncoder().encode(Item(id: 1))
print(data?.count ?? 0)
