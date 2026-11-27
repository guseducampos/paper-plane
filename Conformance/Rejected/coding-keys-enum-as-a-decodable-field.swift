import SwiftUI

struct Item: Decodable {
    let id: Int
    let key: Item.CodingKeys

    enum CodingKeys: String, CodingKey {
        case id
        case key
    }
}

print("made")
