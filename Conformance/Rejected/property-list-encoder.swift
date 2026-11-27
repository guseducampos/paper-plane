import SwiftUI

struct Item: Encodable {
    let id: Int
}

let data = try? PropertyListEncoder().encode(Item(id: 1))
print(data?.count ?? 0)
