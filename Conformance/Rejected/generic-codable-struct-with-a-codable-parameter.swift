import SwiftUI

struct Page<Item: Codable>: Codable {
    let items: [Item]
}

let data = try? JSONEncoder().encode(Page(items: [1, 2]))
print(data?.count ?? 0)
