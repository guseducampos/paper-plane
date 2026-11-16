import SwiftUI

struct Item: Decodable {
    let id: Int
}

let item = try? PropertyListDecoder().decode(Item.self, from: Data())
print(item == nil)
