import SwiftUI

struct Item: Codable {
    let id: Int
}

let data = try JSONEncoder().encode(Item(id: 1))
print(data.count)
