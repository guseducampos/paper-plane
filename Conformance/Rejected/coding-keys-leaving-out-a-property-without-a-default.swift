import SwiftUI

struct Item: Decodable {
    let id: Int
    let name: String

    enum CodingKeys: String, CodingKey {
        case id
    }
}

print("made")
