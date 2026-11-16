import SwiftUI

struct Item: Decodable {
    let id: Int

    enum CodingKeys: String, CodingKey {
        case id
        case name
    }
}

print("made")
